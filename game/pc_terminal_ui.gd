extends Control
## Green monochrome DOS terminal screen for the farm PC.
## Draws pc_terminal.render() lines in phosphor green with
## scanlines and a soft glow, flashing C:\> cursor included
## in the text. Touch: tap a row to select, tap again or
## RUN to play, BACK leaves. Keys: E/D or arrows, Enter,
## Esc. Mouse works through touch emulation.

signal launch_requested(game_id: String)
signal closed

const Terminal := preload("res://game/pc_terminal.gd")

const BG := Color(0.01, 0.05, 0.02)
const PHOSPHOR := Color(0.2, 1.0, 0.4)
const PHOSPHOR_DIM := Color(0.1, 0.55, 0.22)
const LINE_H := 26.0
const MARGIN := Vector2(48, 40)

var state: Dictionary
var _time := 0.0
var _buttons: Array = []  # {rect, label, action}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if state.is_empty():
		open([], true)

func open(owned_ids: Array, free_play := false) -> void:
	state = Terminal.new_state(owned_ids, free_play)
	_time = 0.0
	visible = true
	queue_redraw()

func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	queue_redraw()

func _font_size() -> int:
	var s := get_viewport_rect().size
	return clampi(int(minf(s.x / 46.0, s.y / 34.0)), 13, 26)

func _row_rects() -> Array:
	# Entry rows start after boot lines in render output.
	var out: Array = []
	var size := _font_size()
	var line_h := LINE_H * float(size) / 20.0
	var first := Terminal.BOOT_LINES.size()
	for i in state["entries"].size():
		out.append(Rect2(MARGIN.x,
			MARGIN.y + float(first + i) * line_h - line_h * 0.8,
			get_viewport_rect().size.x - MARGIN.x * 2.0,
			line_h))
	return out

func _layout_buttons() -> void:
	_buttons = []
	var s := get_viewport_rect().size
	var labels := [["▲", "up"], ["▼", "down"],
		["RUN", "run"], ["BACK", "back"]]
	var w := 120.0
	for i in labels.size():
		_buttons.append({
			"rect": Rect2(s.x - MARGIN.x
				- float(labels.size() - i) * (w + 14.0),
				s.y - 84.0, w, 56.0),
			"label": labels[i][0], "action": labels[i][1]})

func _draw() -> void:
	var s := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, s), BG)
	# CRT vignette frame.
	draw_rect(Rect2(Vector2(14, 14), s - Vector2(28, 28)),
		PHOSPHOR_DIM, false, 2.0)
	var font: Font = ThemeDB.fallback_font
	var size := _font_size()
	var line_h := LINE_H * float(size) / 20.0
	var lines := Terminal.render(state, _time)
	# Selected row highlight bar.
	var rows := _row_rects()
	var cursor := int(state["cursor"])
	if cursor >= 0 and cursor < rows.size() \
			and _time > 1.8:
		draw_rect(rows[cursor],
			Color(0.2, 1.0, 0.4, 0.16))
	for i in lines.size():
		var at := MARGIN + Vector2(0, float(i) * line_h)
		# Phosphor glow: dim offset copy under bright text.
		draw_string(font, at + Vector2(1.5, 1.5),
			str(lines[i]), HORIZONTAL_ALIGNMENT_LEFT, -1,
			size, Color(0.1, 0.6, 0.25, 0.45))
		draw_string(font, at, str(lines[i]),
			HORIZONTAL_ALIGNMENT_LEFT, -1, size, PHOSPHOR)
	# Scanlines.
	var y := 0.0
	while y < s.y:
		draw_line(Vector2(0, y), Vector2(s.x, y),
			Color(0, 0, 0, 0.18), 1.0)
		y += 4.0
	_layout_buttons()
	for button in _buttons:
		var rect: Rect2 = button["rect"]
		draw_rect(rect, Color(0.02, 0.12, 0.05))
		draw_rect(rect, PHOSPHOR, false, 2.0)
		draw_string(font,
			rect.position + Vector2(0, rect.size.y * 0.68),
			str(button["label"]),
			HORIZONTAL_ALIGNMENT_CENTER, rect.size.x,
			22, PHOSPHOR)

func _activate() -> void:
	var out := Terminal.activate(state)
	if out["action"] == "launch":
		launch_requested.emit(str(out["game_id"]))
	queue_redraw()

func _do(action: String) -> void:
	match action:
		"up":
			Terminal.move(state, -1)
		"down":
			Terminal.move(state, 1)
		"run":
			_activate()
			return
		"back":
			visible = false
			closed.emit()
			return
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var at: Vector2 = event.position
		for button in _buttons:
			if Rect2(button["rect"]).has_point(at):
				_do(str(button["action"]))
				accept_event()
				return
		var rows := _row_rects()
		for i in rows.size():
			if rows[i].has_point(at):
				if int(state["cursor"]) == i:
					_activate()
				else:
					state["cursor"] = i
					state["message"] = ""
					queue_redraw()
				accept_event()
				return

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed \
			and not event.echo:
		match event.physical_keycode:
			KEY_E, KEY_UP, KEY_W:
				_do("up")
			KEY_D, KEY_DOWN, KEY_S:
				_do("down")
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_R:
				_do("run")
			KEY_ESCAPE, KEY_Q:
				_do("back")

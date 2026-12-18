extends Node2D
## Brick Paddle flagship: textured presentation over the
## pure sim. Brick-textured rows tinted per row, plank
## paddle, glowing ball with trail, particles on break,
## HUD, serve prompt, pause/game-over. Controls: ESDF/
## arrows via bindings, d-pad + A serve, drag moves
## paddle, START/SELECT pause, BACK/Esc leaves.

signal back_requested
signal game_finished(summary: Dictionary)

const Sim := preload("res://game/pellet_maze.gd")
const ArcadeInput := preload("res://game/arcade_input.gd")
const Bindings := preload("res://addons/input/bindings.gd")
const Touch := preload("res://game/arcade_touch.gd")
const Sfx := preload("res://game/arcade_sfx.gd")
const Textures := preload("res://addons/skins/textures.gd")

const ROW_COLORS := [
	Color(0.95, 0.35, 0.35), Color(0.95, 0.58, 0.28),
	Color(0.95, 0.85, 0.32), Color(0.42, 0.90, 0.42),
	Color(0.38, 0.62, 1.0), Color(0.72, 0.48, 0.96)]

var paused := false
var finished := false
var _state: Dictionary
var _bindings: Resource
var _touch: Control
var _sfx: Node
var _prev_frame: Dictionary
var _particles: Array = []
var _trail: Array = []
var _drag_x := -1.0
var _banner := ""
var _banner_left := 0.0
var _tex := {}

func _ready() -> void:
	_bindings = Bindings.new()
	_bindings.load_bindings()
	_prev_frame = ArcadeInput.empty_frame()
	_sfx = Sfx.new()
	add_child(_sfx)
	_touch = Touch.new()
	_touch.visible = visible
	add_child(_touch)
	visibility_changed.connect(
		func() -> void: _touch.visible = visible)
	_touch.back_pressed.connect(
		func() -> void: back_requested.emit())
	for kind in ["brick", "plank"]:
		_tex[kind] = Textures.texture(kind)
	start(12345)

func start(seed_value: int) -> void:
	paused = false
	finished = false
	_particles = []
	_trail = []
	_banner = "LEVEL 1"
	_banner_left = 1.4
	_state = Sim.new_game(seed_value, "normal")
	queue_redraw()

func state() -> Dictionary:
	return _state

func demo_stage() -> void:
	start(4242)
	_state["score"] = 1250
	_banner = ""
	_banner_left = 0.0
	queue_redraw()

func _origin_scale() -> Array:
	var vp := get_viewport_rect().size
	var board_px := Sim.BOARD
	var sf := minf(vp.y / board_px.y, vp.x / board_px.x) * 0.96
	var origin := (vp - board_px * sf) * 0.5
	return [origin, sf]

func _spawn_burst(at: Vector2, color: Color, count: int) -> void:
	for i in count:
		var angle := TAU * float(i) / float(count)
		_particles.append({"pos": at,
			"vel": Vector2(cos(angle), sin(angle))
				* (70.0 + float(i % 5) * 26.0),
			"life": 0.5, "color": color})

func _physics_process(delta: float) -> void:
	if not visible or _state.is_empty():
		return
	_banner_left = maxf(0.0, _banner_left - delta)
	var keep: Array = []
	for p in _particles:
		p["life"] = float(p["life"]) - delta
		p["pos"] += p["vel"] * delta
		p["vel"] = Vector2(p["vel"].x,
			p["vel"].y + 500.0 * delta)
		if float(p["life"]) > 0.0:
			keep.append(p)
	_particles = keep
	var keys := ArcadeInput.frame_from_bindings(
		_prev_frame, _bindings, {})
	_prev_frame = keys
	var touch_frame: Dictionary = _touch.frame()
	var merged := keys.duplicate()
	var dir := Vector2i(keys["dir"]) \
		+ Vector2i(touch_frame["dir"])
	merged["dir"] = Vector2i(clampi(dir.x, -1, 1),
		clampi(dir.y, -1, 1))
	merged["axis"] = Vector2(merged["dir"])
	for key in ["a", "b", "a_pressed", "b_pressed",
			"start", "start_pressed", "select",
			"select_pressed"]:
		merged[key] = bool(keys.get(key, false)) \
			or bool(touch_frame.get(key, false))
	pass
	if merged.get("start_pressed", false) \
			or merged.get("select_pressed", false):
		paused = not paused
	if paused or finished:
		queue_redraw()
		return
	var out: Dictionary = Sim.tick(_state, [merged], delta)
	_state = out["state"]
	for e in out["events"]:
		_sfx.play_event(e)
		match str(e.get("kind", "")):
			"score":
				_spawn_burst(Vector2(360, 300),
					Color(0.6, 1, 0.7), 14)
			"level_clear":
				_banner = "LEVEL %d" % int(_state["level"])
				_banner_left = 1.4
			"game_over":
				finished = true
				game_finished.emit({
					"game_id": "pellet_maze",
					"score": int(_state["score"])})
	pass
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed \
			and event.keycode == KEY_ESCAPE:
		back_requested.emit()
	var os_ := _origin_scale()
	var origin: Vector2 = os_[0]
	var scale_factor: float = os_[1]
	if event is InputEventScreenDrag \
			and event.position.y < get_viewport_rect().size.y * 0.68:
		_drag_x = (event.position.x - origin.x) / scale_factor
	elif event is InputEventScreenTouch and not event.pressed:
		_drag_x = -1.0
	elif event is InputEventMouseMotion \
			and event.button_mask & MOUSE_BUTTON_MASK_LEFT \
			and event.position.y < get_viewport_rect().size.y * 0.68:
		_drag_x = (event.position.x - origin.x) / scale_factor
	elif event is InputEventMouseButton and not event.pressed:
		_drag_x = -1.0

func _draw() -> void:
	if _state.is_empty():
		return
	var vp := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.02, 0.08))
	var os_ := _origin_scale()
	var origin: Vector2 = os_[0]
	var sf: float = os_[1]
	var cell_px := Sim.CELL * sf
	for y in Sim.ROWS:
		for x in Sim.COLS:
			if Sim.MAZE[y][x] == "#":
				var r := Rect2(origin + Vector2(x, y) * cell_px,
					Vector2.ONE * cell_px)
				draw_rect(r.grow(-2), Color(0.08, 0.12, 0.45))
				draw_rect(r.grow(-5), Color(0.05, 0.06, 0.25))
	for key in _state["pellets"]:
		var parts: PackedStringArray = key.split(",")
		var at := origin + (Vector2(int(parts[0]),
			int(parts[1])) + Vector2(0.5, 0.5)) * cell_px
		if _state["pellets"][key] == "o":
			var pulse := 0.8 + 0.2 * sin(Time.get_ticks_msec() / 150.0)
			draw_circle(at, 11 * sf * pulse, Color(1, 0.9, 0.7))
		else:
			draw_circle(at, 3.5 * sf, Color(1, 0.85, 0.65))
	if _state["fruit"].x >= 0:
		var fat := origin + (Vector2(_state["fruit"])
			+ Vector2(0.5, 0.5)) * cell_px
		draw_circle(fat + Vector2(-6, 4) * sf, 8 * sf, Color(0.95, 0.2, 0.3))
		draw_circle(fat + Vector2(7, 6) * sf, 8 * sf, Color(0.95, 0.2, 0.3))
		draw_line(fat, fat + Vector2(4, -12) * sf, Color(0.4, 0.8, 0.3), 3)
	var ghost_colors := [Color(1, 0.3, 0.3), Color(1, 0.6, 0.85),
		Color(0.3, 0.9, 1), Color(1, 0.6, 0.25)]
	for g in _state["ghosts"]:
		var gat := origin + Vector2(g["pos"]) * cell_px
		var col: Color = ghost_colors[int(g["index"])]
		if float(_state["frightened"]) > 0.0 and g["mode"] != "eyes":
			col = Color(0.2, 0.25, 0.95)
		if g["mode"] != "eyes":
			draw_circle(gat + Vector2(0, -4) * sf, 14 * sf, col)
			draw_rect(Rect2(gat + Vector2(-14, -4) * sf,
				Vector2(28, 16) * sf), col)
		draw_circle(gat + Vector2(-6, -6) * sf, 4.5 * sf, Color.WHITE)
		draw_circle(gat + Vector2(6, -6) * sf, 4.5 * sf, Color.WHITE)
		draw_circle(gat + Vector2(-6, -6) * sf, 2.2 * sf, Color(0.1, 0.1, 0.6))
		draw_circle(gat + Vector2(6, -6) * sf, 2.2 * sf, Color(0.1, 0.1, 0.6))
	var pat := origin + Vector2(_state["player"]) * cell_px
	var mouth := 0.35 + 0.3 * absf(sin(Time.get_ticks_msec() / 90.0))
	var base := Vector2(_state["dir"]).angle()
	var points := PackedVector2Array([pat])
	for i in 17:
		var a := base + mouth + (TAU - mouth * 2.0) * float(i) / 16.0
		points.append(pat + Vector2(cos(a), sin(a)) * 15 * sf)
	draw_colored_polygon(points, Color(1, 0.9, 0.15))
	for p in _particles:
		draw_circle(origin + Vector2(p["pos"]) * sf, 4.0,
			Color(p["color"], clampf(
				float(p["life"]) * 2.0, 0.0, 1.0)))
	var font: Font = ThemeDB.fallback_font
	draw_string(font, Vector2(24, 40),
		"SCORE %06d" % int(_state["score"]),
		HORIZONTAL_ALIGNMENT_LEFT, 300, 30,
		Color(0.55, 1, 0.65))
	draw_string(font, Vector2(vp.x * 0.5 - 80, 40),
		"LEVEL %d" % int(_state["level"]),
		HORIZONTAL_ALIGNMENT_CENTER, 160, 30,
		Color(1, 0.9, 0.55))
	for i in int(_state["lives"]):
		draw_circle(Vector2(vp.x - 240 + i * 34, 30), 11,
			Color(0.95, 0.99, 1))
	pass
	if _banner_left > 0.0 and _banner != "":
		draw_string(font, Vector2(vp.x * 0.5 - 200, vp.y * 0.45),
			_banner, HORIZONTAL_ALIGNMENT_CENTER, 400, 52,
			Color(1, 0.92, 0.6))
	if paused:
		draw_rect(Rect2(Vector2.ZERO, vp), Color(0, 0, 0, 0.55))
		draw_string(font, Vector2(vp.x * 0.5 - 200, vp.y * 0.5),
			"PAUSED", HORIZONTAL_ALIGNMENT_CENTER, 400, 56,
			Color.WHITE)
	if finished:
		draw_rect(Rect2(Vector2.ZERO, vp), Color(0, 0, 0, 0.6))
		draw_string(font, Vector2(vp.x * 0.5 - 250, vp.y * 0.46),
			"GAME OVER", HORIZONTAL_ALIGNMENT_CENTER, 500,
			60, Color(1, 0.55, 0.5))
		draw_string(font, Vector2(vp.x * 0.5 - 250, vp.y * 0.46 + 56),
			"SCORE %06d" % int(_state["score"]),
			HORIZONTAL_ALIGNMENT_CENTER, 500, 34, Color.WHITE)

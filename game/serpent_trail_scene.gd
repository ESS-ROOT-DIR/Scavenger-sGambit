extends Node2D
## Brick Paddle flagship: textured presentation over the
## pure sim. Brick-textured rows tinted per row, plank
## paddle, glowing ball with trail, particles on break,
## HUD, serve prompt, pause/game-over. Controls: ESDF/
## arrows via bindings, d-pad + A serve, drag moves
## paddle, START/SELECT pause, BACK/Esc leaves.

signal back_requested
signal game_finished(summary: Dictionary)

const Sim := preload("res://game/serpent_trail.gd")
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
	_state["snake"] = [Vector2i(14, 12), Vector2i(13, 12),
		Vector2i(12, 12), Vector2i(12, 13), Vector2i(12, 14),
		Vector2i(11, 14), Vector2i(10, 14), Vector2i(10, 15)]
	_state["food"] = Vector2i(18, 9)
	_banner = ""
	_banner_left = 0.0
	queue_redraw()

func _origin_scale() -> Array:
	var vp := get_viewport_rect().size
	var board_px := Vector2(Sim.BOARD) * Sim.CELL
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
					"game_id": "serpent_trail",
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
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.04, 0.05, 0.12))
	var os_ := _origin_scale()
	var origin: Vector2 = os_[0]
	var sf: float = os_[1]
	var board_px := Vector2(Sim.BOARD) * Sim.CELL
	var board := Rect2(origin, board_px * sf)
	draw_rect(board.grow(6), Color(0.10, 0.22, 0.12))
	for x in Sim.BOARD.x:
		for y in Sim.BOARD.y:
			var cell := Rect2(origin
				+ Vector2(x, y) * Sim.CELL * sf,
				Vector2.ONE * Sim.CELL * sf)
			draw_rect(cell, Color(0.13, 0.30, 0.16)
				if (x + y) % 2 == 0
				else Color(0.11, 0.26, 0.14))
	var food_at := origin + (Vector2(_state["food"])
		+ Vector2(0.5, 0.5)) * Sim.CELL * sf
	draw_circle(food_at, 10 * sf, Color(0.95, 0.30, 0.28))
	draw_circle(food_at + Vector2(-3, -3) * sf, 3.5 * sf,
		Color(1, 1, 1, 0.8))
	draw_line(food_at, food_at + Vector2(3, -11) * sf,
		Color(0.4, 0.7, 0.3), 3)
	var snake: Array = _state["snake"]
	for i in range(snake.size() - 1, -1, -1):
		var at := origin + (Vector2(snake[i])
			+ Vector2(0.5, 0.5)) * Sim.CELL * sf
		var t := float(i) / maxf(1.0, float(snake.size()))
		var col := Color(0.35, 0.95, 0.45).lerp(
			Color(0.10, 0.55, 0.25), t)
		draw_circle(at, Sim.CELL * 0.46 * sf, col)
		if i == 0:
			draw_circle(at + Vector2(-5, -4) * sf, 3 * sf,
				Color(0.05, 0.1, 0.05))
			draw_circle(at + Vector2(5, -4) * sf, 3 * sf,
				Color(0.05, 0.1, 0.05))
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

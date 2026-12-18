extends Node2D
## Brick Paddle flagship: textured presentation over the
## pure sim. Brick-textured rows tinted per row, plank
## paddle, glowing ball with trail, particles on break,
## HUD, serve prompt, pause/game-over. Controls: ESDF/
## arrows via bindings, d-pad + A serve, drag moves
## paddle, START/SELECT pause, BACK/Esc leaves.

signal back_requested
signal game_finished(summary: Dictionary)

const Sim := preload("res://game/stack_chef.gd")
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
	_touch.a_label = "PEPPER"
	_touch.b_label = ""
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
	_state["invuln"] = 0.0
	_state["chef"] = Vector2(352, Sim.ROWS_Y[1])
	_state["ingredients"][7]["parts"] = [true, true, false, false]
	_banner = ""
	_banner_left = 0.0
	queue_redraw()

func _origin_scale() -> Array:
	var vp := get_viewport_rect().size
	var scale_factor := minf(vp.y / Sim.BOARD.y,
		vp.x / Sim.BOARD.x) * 0.96
	var origin := (vp - Sim.BOARD * scale_factor) * 0.5
	return [origin, scale_factor]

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
				_spawn_burst(e.get("pos", Vector2(384, 300)),
					Color(1, 0.85, 0.45), 14)
			"level_clear":
				_banner = "LEVEL %d" % int(_state["level"])
				_banner_left = 1.4
			"game_over":
				finished = true
				game_finished.emit({
					"game_id": "stack_chef",
					"score": int(_state["score"])})
	pass
	queue_redraw()

func _spawn_burst(at: Vector2, color: Color, count: int) -> void:
	for i in count:
		var angle := TAU * float(i) / float(count)
		_particles.append({"pos": at,
			"vel": Vector2(cos(angle), sin(angle))
				* (70.0 + float(i % 5) * 26.0),
			"life": 0.5, "color": color})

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
	var board := Rect2(origin, Sim.BOARD * sf)
	draw_rect(board.grow(6), Color(0.22, 0.14, 0.10))
	draw_rect(board, Color(0.13, 0.09, 0.12))
	for lx in Sim.LADDERS_X:
		var top := origin + Vector2(lx, Sim.ROWS_Y[0]) * sf
		var bot := origin + Vector2(lx, Sim.ROWS_Y[4]) * sf
		draw_line(top + Vector2(-13, 0) * sf,
			bot + Vector2(-13, 0) * sf, Color(0.75, 0.8, 0.85), 4)
		draw_line(top + Vector2(13, 0) * sf,
			bot + Vector2(13, 0) * sf, Color(0.75, 0.8, 0.85), 4)
		for i in 16:
			var ry := lerpf(top.y, bot.y, float(i) / 15.0)
			draw_line(Vector2(top.x - 13 * sf, ry),
				Vector2(top.x + 13 * sf, ry),
				Color(0.75, 0.8, 0.85), 3)
	for ry in Sim.ROWS_Y:
		draw_texture_rect(_tex["plank"], Rect2(
			origin + Vector2(24, ry) * sf,
			Vector2(Sim.BOARD.x - 48, 13) * sf), false,
			Color(1.05, 0.9, 0.75))
	for sx in Sim.STACKS_X:
		var plate := origin + Vector2(sx, Sim.PLATE_Y) * sf
		var pts := PackedVector2Array()
		for k in 24:
			var a := k * TAU / 24.0
			pts.append(plate + Vector2(cos(a) * 78,
				sin(a) * 17) * sf)
		draw_colored_polygon(pts, Color(0.92, 0.94, 0.97))
		var pts2 := PackedVector2Array()
		for k in 24:
			var a2 := k * TAU / 24.0
			pts2.append(plate + Vector2(cos(a2) * 58,
				sin(a2) * 11) * sf)
		draw_colored_polygon(pts2, Color(0.78, 0.82, 0.88))
	var ing_colors := {"bun_top": Color(0.96, 0.72, 0.38),
		"lettuce": Color(0.45, 0.88, 0.40),
		"patty": Color(0.45, 0.27, 0.16),
		"cheese": Color(0.98, 0.78, 0.25),
		"tomato": Color(0.92, 0.32, 0.28),
		"bun_bottom": Color(0.93, 0.66, 0.34)}
	for ing in _state["ingredients"]:
		var col: Color = ing_colors[ing["kind"]]
		for part in 4:
			var pressed: bool = ing["parts"][part]
			var at := origin + Vector2(
				float(ing["x"]) - 72 + part * 36,
				float(ing["y"]) + (7 if pressed else 0)) * sf
			draw_rect(Rect2(at, Vector2(34, 15) * sf), col)
			draw_rect(Rect2(at, Vector2(34, 5) * sf),
				Color(1, 1, 1, 0.30))
	for cloud in _state["pepper_clouds"]:
		draw_circle(origin + Vector2(cloud["pos"]) * sf,
			30 * sf, Color(0.9, 0.9, 0.85, 0.45))
	for e in _state["enemies"]:
		var at := origin + Vector2(e["pos"]) * sf
		var ecol := Color(0.85, 0.45, 0.30)
		if e["kind"] == "pickle":
			ecol = Color(0.35, 0.75, 0.35)
		elif e["kind"] == "egg":
			ecol = Color(0.97, 0.95, 0.88)
		draw_circle(at + Vector2(0, -16) * sf, 17 * sf, ecol)
		draw_rect(Rect2(at + Vector2(-15, -4) * sf,
			Vector2(30, 30) * sf), ecol)
		draw_circle(at + Vector2(-6, -20) * sf, 3.5 * sf,
			Color(0.08, 0.08, 0.1))
		draw_circle(at + Vector2(6, -20) * sf, 3.5 * sf,
			Color(0.08, 0.08, 0.1))
		if float(e["stun"]) > 0.0:
			draw_string(ThemeDB.fallback_font,
				at + Vector2(-14, -42) * sf, "* *",
				HORIZONTAL_ALIGNMENT_CENTER, 28, 22,
				Color(1, 0.9, 0.4))
	var chef := origin + Vector2(_state["chef"]) * sf
	if float(_state["invuln"]) <= 0.0 \
			or int(Time.get_ticks_msec() / 120) % 2 == 0:
		draw_rect(Rect2(chef + Vector2(-14, -34) * sf,
			Vector2(28, 34) * sf), Color(0.96, 0.96, 0.98))
		draw_circle(chef + Vector2(0, -44) * sf, 13 * sf,
			Color(0.98, 0.80, 0.62))
		draw_rect(Rect2(chef + Vector2(-16, -66) * sf,
			Vector2(32, 16) * sf), Color(1, 1, 1))
		draw_circle(chef + Vector2(-10, -62) * sf, 11 * sf,
			Color(1, 1, 1))
		draw_circle(chef + Vector2(10, -62) * sf, 11 * sf,
			Color(1, 1, 1))
		draw_rect(Rect2(chef + Vector2(-14, -18) * sf,
			Vector2(28, 7) * sf), Color(0.9, 0.3, 0.3))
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
	draw_string(font, Vector2(24, vp.y - 24),
		"PEPPER x%d" % int(_state["pepper"]),
		HORIZONTAL_ALIGNMENT_LEFT, 220, 26,
		Color(1, 0.85, 0.5))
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

extends Node2D
## Formation Strike flagship: starfield, textured
## formation ships, divers, particles, HUD,
## pause/game-over. ESDF/d-pad move, A fire, drag
## moves ship, START/SELECT pause, BACK/Esc leaves.

signal back_requested
signal game_finished(summary: Dictionary)

const Sim := preload("res://game/formation_strike.gd")
const ArcadeInput := preload("res://game/arcade_input.gd")
const Bindings := preload("res://addons/input/bindings.gd")
const Touch := preload("res://game/arcade_touch.gd")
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
	_state["dual"] = true
	_state["weapon"] = 2
	for i in range(0, _state["enemies"].size(), 7):
		_state["enemies"][i]["alive"] = false
	_state["enemies"][10]["mode"] = "dive"
	_state["enemies"][10]["from"] = _state["enemies"][10]["pos"]
	_state["bullets"] = [{"pos": Vector2(288, 520),
		"vel": Vector2(0, -560)}]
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
	if _drag_x >= 0.0:
		var dx := _drag_x - float(_state["ship_x"])
		merged["axis"] = Vector2(clampf(dx / 40.0, -1, 1), 0)
		merged["dir"] = Vector2i(
			1 if dx > 6 else (-1 if dx < -6 else 0), 0)
	if merged.get("start_pressed", false) \
			or merged.get("select_pressed", false):
		paused = not paused
	if paused or finished:
		queue_redraw()
		return
	var out: Dictionary = Sim.tick(_state, [merged], delta)
	_state = out["state"]
	for e in out["events"]:
		match str(e.get("kind", "")):
			"score":
				_spawn_burst(e.get("pos", Vector2(288, 300)),
					Color(1, 0.7, 0.4), 16)
			"level_clear":
				_banner = "LEVEL %d" % int(_state["level"])
				_banner_left = 1.4
			"game_over":
				finished = true
				game_finished.emit({
					"game_id": "formation_strike",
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
	if event is InputEventScreenDrag:
		_drag_x = (event.position.x - origin.x) / scale_factor
	elif event is InputEventScreenTouch and not event.pressed:
		_drag_x = -1.0
	elif event is InputEventMouseMotion \
			and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_drag_x = (event.position.x - origin.x) / scale_factor
	elif event is InputEventMouseButton and not event.pressed:
		_drag_x = -1.0

func _draw_ship(ship: Vector2, sf: float) -> void:
	if float(_state["invuln"]) > 0.0 \
			and int(Time.get_ticks_msec() / 120) % 2 == 1:
		return
	draw_colored_polygon(PackedVector2Array([
		ship + Vector2(0, -30) * sf,
		ship + Vector2(26, 20) * sf,
		ship + Vector2(8, 10) * sf,
		ship + Vector2(-8, 10) * sf,
		ship + Vector2(-26, 20) * sf]),
		Color(0.45, 0.85, 1))
	draw_circle(ship + Vector2(0, -8) * sf, 8 * sf,
		Color(1, 1, 1, 0.9))
	draw_colored_polygon(PackedVector2Array([
		ship + Vector2(-7, 16) * sf,
		ship + Vector2(7, 16) * sf,
		ship + Vector2(0, 34) * sf]),
		Color(1, 0.62, 0.25, 0.85))

func _draw() -> void:
	if _state.is_empty():
		return
	var vp := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.04, 0.05, 0.12))
	var os_ := _origin_scale()
	var origin: Vector2 = os_[0]
	var sf: float = os_[1]
	var board := Rect2(origin, Sim.BOARD * sf)
	draw_rect(board.grow(6), Color(0.08, 0.10, 0.22))
	draw_rect(board, Color(0.02, 0.03, 0.09))
	for i in 90:
		var sx := origin.x + float((i * 173) % 560) * sf
		var sy := origin.y + float((i * 291) % 750) * sf
		draw_circle(Vector2(sx, sy), 1.6,
			Color(1, 1, 1, 0.35 + 0.4 * float(i % 3) / 2.0))
	for e in _state["enemies"]:
		if not e["alive"]:
			continue
		var at := origin + Vector2(e["pos"]) * sf
		var col: Color = ROW_COLORS[
			int(e["row"]) % ROW_COLORS.size()]
		var w := 34.0 * sf
		draw_colored_polygon(PackedVector2Array([
			at + Vector2(-w * 0.5, -w * 0.32),
			at + Vector2(w * 0.5, -w * 0.32),
			at + Vector2(w * 0.28, w * 0.30),
			at + Vector2(0, w * 0.12),
			at + Vector2(-w * 0.28, w * 0.30)]), col)
		draw_circle(at + Vector2(0, -w * 0.08), w * 0.20,
			Color(1, 1, 1, 0.85))
		draw_circle(at + Vector2(-w * 0.34, w * 0.18),
			w * 0.10, Color(1, 0.85, 0.4))
		draw_circle(at + Vector2(w * 0.34, w * 0.18),
			w * 0.10, Color(1, 0.85, 0.4))
	for e in _state["enemies"]:
		if e["alive"] and e["mode"] == "beam" \
				and float(e["t"]) > 1.2:
			var bat := origin + Vector2(e["pos"]) * sf
			draw_colored_polygon(PackedVector2Array([
				bat + Vector2(-14, 14) * sf,
				bat + Vector2(14, 14) * sf,
				bat + Vector2(52, Sim.SHIP_Y
					- float(e["pos"].y)) * sf,
				bat + Vector2(-52, Sim.SHIP_Y
					- float(e["pos"].y)) * sf]),
				Color(0.55, 0.95, 1, 0.20))
		if e["alive"] and e.get("carrying", false):
			var cat := origin + Vector2(e["pos"]) * sf
			_draw_ship(cat + Vector2(0, 34) * sf, sf * 0.8)
	for b in _state["bullets"]:
		var at := origin + Vector2(b["pos"]) * sf
		draw_rect(Rect2(at - Vector2(2.5, 11) * sf,
			Vector2(5, 22) * sf), Color(0.65, 1, 0.75))
	for b in _state["enemy_bullets"]:
		var at := origin + Vector2(b["pos"]) * sf
		draw_circle(at, 5.0 * sf, Color(1, 0.45, 0.4))
	for pu in _state.get("powerups", []):
		var pat := origin + Vector2(pu["pos"]) * sf
		draw_circle(pat, 15 * sf, Color(0.35, 1, 0.55, 0.9))
		draw_string(ThemeDB.fallback_font,
			pat + Vector2(-8, 7), "W",
			HORIZONTAL_ALIGNMENT_CENTER, 16, 22,
			Color(0.03, 0.2, 0.08))
	var ship_offsets := [0.0]
	if _state.get("dual", false):
		ship_offsets = [-26.0, 26.0]
	for ship_off in ship_offsets:
		_draw_ship(origin + Vector2(
			float(_state["ship_x"]) + ship_off,
			Sim.SHIP_Y) * sf, sf)
	var ship := origin + Vector2(
		float(_state["ship_x"]), Sim.SHIP_Y) * sf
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
	if _drag_x >= 0.0:
		var dx := _drag_x - float(_state["ship_x"])
		merged["axis"] = Vector2(clampf(dx / 40.0, -1, 1), 0)
		merged["dir"] = Vector2i(
			1 if dx > 6 else (-1 if dx < -6 else 0), 0)
	if merged.get("start_pressed", false) \
			or merged.get("select_pressed", false):
		paused = not paused
	if paused or finished:
		queue_redraw()
		return
	var out: Dictionary = Sim.tick(_state, [merged], delta)
	_state = out["state"]
	for e in out["events"]:
		match str(e.get("kind", "")):
			"score":
				_spawn_burst(e.get("pos", Vector2(288, 300)),
					Color(1, 0.7, 0.4), 16)
			"level_clear":
				_banner = "LEVEL %d" % int(_state["level"])
				_banner_left = 1.4
			"game_over":
				finished = true
				game_finished.emit({
					"game_id": "formation_strike",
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
	if event is InputEventScreenDrag:
		_drag_x = (event.position.x - origin.x) / scale_factor
	elif event is InputEventScreenTouch and not event.pressed:
		_drag_x = -1.0
	elif event is InputEventMouseMotion \
			and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_drag_x = (event.position.x - origin.x) / scale_factor
	elif event is InputEventMouseButton and not event.pressed:
		_drag_x = -1.0

func _draw_ship(ship: Vector2, sf: float) -> void:
	if float(_state["invuln"]) > 0.0 \
			and int(Time.get_ticks_msec() / 120) % 2 == 1:
		return
	draw_colored_polygon(PackedVector2Array([
		ship + Vector2(0, -30) * sf,
		ship + Vector2(26, 20) * sf,
		ship + Vector2(8, 10) * sf,
		ship + Vector2(-8, 10) * sf,
		ship + Vector2(-26, 20) * sf]),
		Color(0.45, 0.85, 1))
	draw_circle(ship + Vector2(0, -8) * sf, 8 * sf,
		Color(1, 1, 1, 0.9))
	draw_colored_polygon(PackedVector2Array([
		ship + Vector2(-7, 16) * sf,
		ship + Vector2(7, 16) * sf,
		ship + Vector2(0, 34) * sf]),
		Color(1, 0.62, 0.25, 0.85))

func _draw() -> void:
	if _state.is_empty():
		return
	var vp := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.04, 0.05, 0.12))
	var os_ := _origin_scale()
	var origin: Vector2 = os_[0]
	var sf: float = os_[1]
	var board := Rect2(origin, Sim.BOARD * sf)
	draw_rect(board.grow(6), Color(0.08, 0.10, 0.22))
	draw_rect(board, Color(0.02, 0.03, 0.09))
	for i in 90:
		var sx := origin.x + float((i * 173) % 560) * sf
		var sy := origin.y + float((i * 291) % 750) * sf
		draw_circle(Vector2(sx, sy), 1.6,
			Color(1, 1, 1, 0.35 + 0.4 * float(i % 3) / 2.0))
	for e in _state["enemies"]:
		if not e["alive"]:
			continue
		var at := origin + Vector2(e["pos"]) * sf
		var col: Color = ROW_COLORS[
			int(e["row"]) % ROW_COLORS.size()]
		var w := 34.0 * sf
		draw_colored_polygon(PackedVector2Array([
			at + Vector2(-w * 0.5, -w * 0.32),
			at + Vector2(w * 0.5, -w * 0.32),
			at + Vector2(w * 0.28, w * 0.30),
			at + Vector2(0, w * 0.12),
			at + Vector2(-w * 0.28, w * 0.30)]), col)
		draw_circle(at + Vector2(0, -w * 0.08), w * 0.20,
			Color(1, 1, 1, 0.85))
		draw_circle(at + Vector2(-w * 0.34, w * 0.18),
			w * 0.10, Color(1, 0.85, 0.4))
		draw_circle(at + Vector2(w * 0.34, w * 0.18),
			w * 0.10, Color(1, 0.85, 0.4))
	for e in _state["enemies"]:
		if e["alive"] and e["mode"] == "beam" \
				and float(e["t"]) > 1.2:
			var bat := origin + Vector2(e["pos"]) * sf
			draw_colored_polygon(PackedVector2Array([
				bat + Vector2(-14, 14) * sf,
				bat + Vector2(14, 14) * sf,
				bat + Vector2(52, Sim.SHIP_Y
					- float(e["pos"].y)) * sf,
				bat + Vector2(-52, Sim.SHIP_Y
					- float(e["pos"].y)) * sf]),
				Color(0.55, 0.95, 1, 0.20))
		if e["alive"] and e.get("carrying", false):
			var cat := origin + Vector2(e["pos"]) * sf
			_draw_ship(cat + Vector2(0, 34) * sf, sf * 0.8)
	for b in _state["bullets"]:
		var at := origin + Vector2(b["pos"]) * sf
		draw_rect(Rect2(at - Vector2(2.5, 11) * sf,
			Vector2(5, 22) * sf), Color(0.65, 1, 0.75))
	for b in _state["enemy_bullets"]:
		var at := origin + Vector2(b["pos"]) * sf
		draw_circle(at, 5.0 * sf, Color(1, 0.45, 0.4))
	for pu in _state.get("powerups", []):
		var pat := origin + Vector2(pu["pos"]) * sf
		draw_circle(pat, 15 * sf, Color(0.35, 1, 0.55, 0.9))
		draw_string(ThemeDB.fallback_font,
			pat + Vector2(-8, 7), "W",
			HORIZONTAL_ALIGNMENT_CENTER, 16, 22,
			Color(0.03, 0.2, 0.08))
	var ship_offsets := [0.0]
	if _state.get("dual", false):
		ship_offsets = [-26.0, 26.0]
	for ship_off in ship_offsets:
		_draw_ship(origin + Vector2(
			float(_state["ship_x"]) + ship_off,
			Sim.SHIP_Y) * sf, sf)
	var ship := origin + Vector2(
		float(_state["ship_x"]), Sim.SHIP_Y) * sf
	if float(_state["invuln"]) <= 0.0 \
			or int(Time.get_ticks_msec() / 120) % 2 == 0:
		draw_colored_polygon(PackedVector2Array([
			ship + Vector2(0, -30) * sf,
			ship + Vector2(26, 20) * sf,
			ship + Vector2(8, 10) * sf,
			ship + Vector2(-8, 10) * sf,
			ship + Vector2(-26, 20) * sf]),
			Color(0.45, 0.85, 1))
		draw_circle(ship + Vector2(0, -8) * sf, 8 * sf,
			Color(1, 1, 1, 0.9))
		draw_colored_polygon(PackedVector2Array([
			ship + Vector2(-7, 16) * sf,
			ship + Vector2(7, 16) * sf,
			ship + Vector2(0, 34) * sf]),
			Color(1, 0.62, 0.25, 0.85))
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

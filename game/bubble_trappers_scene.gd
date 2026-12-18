extends Node2D
## Bubble Trappers flagship scene: textured presentation
## over the pure sim. Procedural textures from
## addons/skins/textures.gd (brick platforms, scale/fur
## critters, plank floor), gradient night-garden backdrop,
## particles on pop/trap/fruit, full HUD, pause and game
## over overlays. Controls complete: P1 ESDF through
## bindings, P2 arrows + comma/period, touch d-pad left /
## SELECT-START bottom middle / A-B right, gamepad stick +
## buttons, START or SELECT pauses, BACK/Esc leaves.
## Sim stays authoritative; this node draws and gathers.

signal back_requested
signal game_finished(summary: Dictionary)

const Bubble := preload("res://game/bubble_trappers.gd")
const Session := preload("res://game/arcade_session.gd")
const ArcadeInput := preload("res://game/arcade_input.gd")
const Bindings := preload("res://addons/input/bindings.gd")
const Touch := preload("res://game/arcade_touch.gd")
const Sfx := preload("res://game/arcade_sfx.gd")
const Textures := preload("res://addons/skins/textures.gd")

const BOARD := Vector2(768, 624)
const PALETTES := [
	{"sky_top": Color(0.05, 0.08, 0.22),
		"sky_bot": Color(0.16, 0.3, 0.42),
		"platform": Color(0.55, 0.75, 0.95),
		"floor": Color(0.4, 0.6, 0.45)},
	{"sky_top": Color(0.16, 0.05, 0.24),
		"sky_bot": Color(0.42, 0.2, 0.38),
		"platform": Color(0.95, 0.65, 0.55),
		"floor": Color(0.55, 0.45, 0.6)},
	{"sky_top": Color(0.03, 0.14, 0.12),
		"sky_bot": Color(0.12, 0.38, 0.3),
		"platform": Color(0.6, 0.95, 0.7),
		"floor": Color(0.45, 0.62, 0.4)},
]

var players := 1
var ai_partner := true
var seed_value := 12345
var paused := false
var finished := false

var _state: Dictionary
var _session: Dictionary
var _bindings: Resource
var _touch: Control
var _sfx: Node
var _prev_frame: Dictionary
var _prev_frame2: Dictionary
var _particles: Array = []
var _banner := ""
var _banner_left := 0.0
var _time := 0.0
var _tex := {}

func _ready() -> void:
	_bindings = Bindings.new()
	_bindings.load_bindings()
	_prev_frame = ArcadeInput.empty_frame()
	_prev_frame2 = ArcadeInput.empty_frame()
	# Touch is a direct child, NOT a CanvasLayer:
	# CanvasLayer ignores parent visibility and the
	# controller leaked over the whole farm.
	_sfx = Sfx.new()
	add_child(_sfx)
	_touch = Touch.new()
	_touch.a_label = "BLOW"
	_touch.b_label = "JUMP"
	_touch.visible = visible
	add_child(_touch)
	visibility_changed.connect(
		func() -> void: _touch.visible = visible)
	_touch.back_pressed.connect(
		func() -> void: back_requested.emit())
	for kind in ["brick", "plank", "scale", "fur", "leaf"]:
		_tex[kind] = Textures.texture(kind)
	_tex["scale_round"] = _round_texture("scale")
	_tex["fur_round"] = _round_texture("fur")
	start(players, ai_partner, seed_value)

## Circular-masked copy of a procedural texture so bodies
## read round, not square-cornered.
func _round_texture(kind: String) -> ImageTexture:
	var src: Image = Textures.texture(kind).get_image()
	var size := src.get_width()
	var img := Image.create(size, size, false,
		Image.FORMAT_RGBA8)
	var center := Vector2(size, size) * 0.5
	for y in size:
		for x in size:
			var d := Vector2(x, y).distance_to(center) \
				/ (float(size) * 0.5)
			var px := src.get_pixel(x, y)
			px.a = clampf((1.0 - d) * 24.0, 0.0, 1.0)
			img.set_pixel(x, y, px)
	return ImageTexture.create_from_image(img)

func start(p_players: int, p_ai: bool, p_seed: int) -> void:
	players = p_players
	ai_partner = p_ai
	seed_value = p_seed
	paused = false
	finished = false
	_particles = []
	_banner = "LEVEL 1"
	_banner_left = 1.6
	_state = Bubble.new_game(seed_value, "normal",
		players, ai_partner)
	_session = Session.new_session("bubble_trappers",
		seed_value, "normal", 3)
	queue_redraw()

func state() -> Dictionary:
	return _state

## Deterministic staged moment for screenshots and pins:
## both trappers, a trapped critter mid-chain, fruit out.
func demo_stage() -> void:
	start(2, false, 4242)
	_state["players"][0]["pos"] = Vector2(210, 588)
	_state["players"][0]["facing"] = 1
	_state["players"][0]["score"] = 2500
	_state["players"][1]["pos"] = Vector2(560, 588)
	_state["players"][1]["facing"] = -1
	_state["players"][1]["score"] = 1800
	_state["enemies"][0]["state"] = "trapped"
	_state["enemies"][1]["state"] = "trapped"
	_state["enemies"][2]["pos"] = Vector2(384, 328)
	_state["bubbles"] = [
		{"pos": Vector2(330, 470), "vel": Vector2.ZERO,
			"phase": "float", "age": 1.0, "trapped": 0,
			"owner": 0},
		{"pos": Vector2(420, 430), "vel": Vector2.ZERO,
			"phase": "float", "age": 2.0, "trapped": 1,
			"owner": 1},
		{"pos": Vector2(300, 540), "vel": Vector2(260, 0),
			"phase": "travel", "age": 0.1, "trapped": -1,
			"owner": 0}]
	_state["enemies"][0]["pos"] = Vector2(330, 470)
	_state["enemies"][1]["pos"] = Vector2(420, 430)
	_state["fruits"] = [
		{"pos": Vector2(384, 580), "vel": Vector2.ZERO,
			"age": 0.0, "value": 200},
		{"pos": Vector2(180, 460), "vel": Vector2.ZERO,
			"age": 0.0, "value": 100}]
	_banner = ""
	_banner_left = 0.0
	_spawn_burst(Vector2(420, 430), Color(0.8, 0.95, 1.0), 14)
	queue_redraw()

func _spawn_burst(at: Vector2, color: Color, count: int) -> void:
	for i in count:
		var angle := TAU * float(i) / float(count)
		_particles.append({"pos": at,
			"vel": Vector2(cos(angle), sin(angle))
				* (60.0 + float(i % 5) * 22.0),
			"life": 0.55, "color": color})

func _handle_events(events: Array) -> void:
	for e in events:
		_sfx.play_event(e)
		match str(e.get("kind", "")):
			"sound":
				match str(e.get("name", "")):
					"pop":
						for b in _state["bubbles"]:
							pass
						_spawn_burst(Vector2(384, 300),
							Color(0.85, 0.97, 1.0), 10)
					"trap":
						_banner = ""
					"fruit":
						_spawn_burst(Vector2(384, 560),
							Color(1.0, 0.7, 0.3), 8)
			"level_clear":
				_banner = "LEVEL %d CLEAR!" % int(
					e.get("level", 1))
				_banner_left = 1.8
			"game_over":
				finished = true
				game_finished.emit({
					"game_id": "bubble_trappers",
					"score": int(_state["players"][0]
						["score"]),
					"level": int(_state["level"]),
					"seconds": float(_session.get(
						"elapsed", 0.0))})

## One deterministic step; physics calls it, pins call it.
func step(frames: Array, dt: float) -> Array:
	if paused or finished:
		return []
	if not Session.advance(_session, dt):
		return []
	var out := Bubble.tick(_state, frames, dt)
	_state = out["state"]
	_handle_events(out["events"])
	var applied := Session.apply_events(_session,
		out["events"])
	queue_redraw()
	return applied

func toggle_pause() -> void:
	if finished:
		return
	paused = not paused
	Session.set_paused(_session, paused)
	queue_redraw()

func _physics_process(delta: float) -> void:
	if not visible or _state.is_empty():
		return
	_time += delta
	_banner_left = maxf(0.0, _banner_left - delta)
	var keep: Array = []
	for p in _particles:
		p["life"] = float(p["life"]) - delta
		p["pos"] += p["vel"] * delta
		p["vel"] = Vector2(p["vel"].x,
			p["vel"].y + 240.0 * delta)
		if float(p["life"]) > 0.0:
			keep.append(p)
	_particles = keep
	var keys := ArcadeInput.frame_from_bindings(
		_prev_frame, _bindings, _gamepad_raw())
	_prev_frame = keys
	var touch_frame: Dictionary = _touch.frame()
	var merged := _merge(keys, touch_frame)
	if merged.get("start_pressed", false) \
			or merged.get("select_pressed", false) \
			or merged.get("pause_pressed", false):
		toggle_pause()
	step([merged, _p2_frame()], delta)
	queue_redraw()

func _gamepad_raw() -> Dictionary:
	var axis := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X),
		Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	return {"axis": axis if axis.length() > 0.25
			else Vector2.ZERO,
		"a": Input.is_joy_button_pressed(0, JOY_BUTTON_X)
			or Input.is_joy_button_pressed(0, JOY_BUTTON_A),
		"b": Input.is_joy_button_pressed(0, JOY_BUTTON_B)
			or Input.is_joy_button_pressed(0, JOY_BUTTON_Y),
		"start": Input.is_joy_button_pressed(0,
			JOY_BUTTON_START),
		"select": Input.is_joy_button_pressed(0,
			JOY_BUTTON_BACK)}

func _merge(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := a.duplicate()
	var dir := Vector2i(a["dir"]) + Vector2i(b["dir"])
	out["dir"] = Vector2i(clampi(dir.x, -1, 1),
		clampi(dir.y, -1, 1))
	out["axis"] = Vector2(out["dir"])
	for key in ["a", "b", "a_pressed", "b_pressed", "start",
			"start_pressed", "select", "select_pressed",
			"pause", "pause_pressed"]:
		out[key] = bool(a.get(key, false)) \
			or bool(b.get(key, false))
	return out

func _p2_frame() -> Dictionary:
	var raw := {
		"left": Input.is_physical_key_pressed(KEY_LEFT),
		"right": Input.is_physical_key_pressed(KEY_RIGHT),
		"up": Input.is_physical_key_pressed(KEY_UP),
		"down": Input.is_physical_key_pressed(KEY_DOWN),
		"a": Input.is_physical_key_pressed(KEY_COMMA),
		"b": Input.is_physical_key_pressed(KEY_PERIOD),
	}
	var frame := ArcadeInput.with_edges(_prev_frame2,
		ArcadeInput.normalize(raw))
	_prev_frame2 = frame
	return frame

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed \
			and not event.echo \
			and event.physical_keycode == KEY_ESCAPE:
		back_requested.emit()

func _origin_scale() -> Array:
	var view := get_viewport_rect().size
	var s := minf(view.x / BOARD.x, (view.y - 52.0) / BOARD.y)
	return [Vector2((view.x - BOARD.x * s) * 0.5,
		52.0 + (view.y - 52.0 - BOARD.y * s) * 0.5), s]

func _palette() -> Dictionary:
	return PALETTES[(int(_state["level"]) - 1)
		% PALETTES.size()]

func _draw() -> void:
	if _state.is_empty():
		return
	var view := get_viewport_rect().size
	var pal := _palette()
	# Gradient sky bands.
	for i in 24:
		var t := float(i) / 23.0
		draw_rect(Rect2(0, view.y * t, view.x, view.y / 24.0
			+ 1.0), pal["sky_top"].lerp(pal["sky_bot"], t))
	var os := _origin_scale()
	var origin: Vector2 = os[0]
	var s: float = os[1]
	# Deterministic stars + drifting background bubbles.
	for i in 90:
		var sx := fposmod(float(i * 137 % 768), 768.0)
		var sy := fposmod(float(i * 89 % 560), 560.0)
		var tw := 0.35 + 0.3 * sin(_time * 2.0 + float(i))
		draw_circle(origin + Vector2(sx, sy) * s,
			1.6 * s, Color(1, 1, 1, tw))
	for i in 14:
		var bx := fposmod(float(i * 211 % 768)
			+ sin(_time * 0.4 + float(i)) * 8.0, 768.0)
		var by := fposmod(float(i * 167 % 624)
			- _time * 9.0, 624.0)
		draw_arc(origin + Vector2(bx, by) * s,
			(7.0 + float(i % 4) * 4.0) * s, 0, TAU, 24,
			Color(0.8, 0.93, 1.0, 0.16), 1.6)
	# Moon and hanging vines dress the empty sky.
	var moon := origin + Vector2(660, 84) * s
	draw_circle(moon, 34.0 * s, Color(0.97, 0.95, 0.82, 0.92))
	draw_circle(moon + Vector2(-13, -6) * s, 30.0 * s,
		pal["sky_top"].lerp(pal["sky_bot"], 0.18))
	for i in 9:
		var vx := origin.x + float(i * 96 + 30) * s
		var vlen := (46.0 + float(i % 3) * 30.0) * s
		draw_line(Vector2(vx, origin.y),
			Vector2(vx + sin(_time + float(i)) * 4.0,
				origin.y + vlen),
			Color(0.25, 0.55, 0.35, 0.8), 2.4)
		for j in 4:
			draw_circle(Vector2(vx + (6.0 if j % 2 else -6.0),
				origin.y + vlen * float(j + 1) / 4.0),
				4.6 * s, Color(0.35, 0.72, 0.42, 0.85))
	# Platforms: brick texture, tinted, bright top edge.
	for r in _state["platforms"]:
		var rect := Rect2(origin + Vector2(r[0], r[1]) * s,
			Vector2(r[2], r[3]) * s)
		var is_floor: bool = float(r[1]) >= 590.0
		draw_texture_rect(_tex["plank" if is_floor
				else "brick"], rect, true,
			pal["floor"] if is_floor else pal["platform"])
		draw_rect(Rect2(rect.position,
			Vector2(rect.size.x, 3.0 * s)),
			Color(1, 1, 1, 0.55))
		draw_rect(rect, Color(0, 0, 0, 0.35), false, 1.5)
	for f in _state["fruits"]:
		_draw_fruit(origin + Vector2(f["pos"]) * s, s)
	for e in _state["enemies"]:
		if e["state"] == "free":
			_draw_enemy(origin + Vector2(e["pos"]) * s, s, e)
	for b in _state["bubbles"]:
		_draw_bubble(origin + Vector2(b["pos"]) * s, s, b)
	for p in _state["players"]:
		if p["state"] != "dead":
			_draw_player(origin + Vector2(p["pos"]) * s, s, p)
	for p in _particles:
		draw_circle(origin + Vector2(p["pos"]) * s, 3.2 * s,
			Color(p["color"], clampf(
				float(p["life"]) * 1.8, 0.0, 1.0)))
	_draw_hud(view, s)
	if _banner_left > 0.0 and _banner != "":
		_center_text(_banner, view.y * 0.42, 44,
			Color(1.0, 0.95, 0.6))
	if paused:
		draw_rect(Rect2(Vector2.ZERO, view),
			Color(0, 0, 0, 0.55))
		_center_text("PAUSED", view.y * 0.44, 52, Color.WHITE)
		_center_text("START / SELECT to resume",
			view.y * 0.52, 22, Color(0.85, 0.9, 1.0))
	if finished:
		draw_rect(Rect2(Vector2.ZERO, view),
			Color(0, 0, 0, 0.6))
		_center_text("GAME OVER", view.y * 0.42, 56,
			Color(1.0, 0.6, 0.5))
		_center_text("BACK to leave the PC",
			view.y * 0.52, 22, Color.WHITE)

func _center_text(text: String, y: float, size: int,
		color: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var view := get_viewport_rect().size
	draw_string(font, Vector2(2, y + 2), text,
		HORIZONTAL_ALIGNMENT_CENTER, view.x, size,
		Color(0, 0, 0, 0.6))
	draw_string(font, Vector2(0, y), text,
		HORIZONTAL_ALIGNMENT_CENTER, view.x, size, color)

func _draw_hud(view: Vector2, s: float) -> void:
	var font: Font = ThemeDB.fallback_font
	draw_rect(Rect2(0, 0, view.x, 52), Color(0, 0, 0, 0.45))
	var p1: Dictionary = _state["players"][0]
	draw_string(font, Vector2(24, 36),
		"P1  %06d" % int(p1["score"]),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 28,
		Color(0.45, 1.0, 0.55))
	for i in int(p1["lives"]):
		draw_circle(Vector2(210 + i * 30, 26), 10,
			Color(0.35, 0.9, 0.45))
		draw_arc(Vector2(210 + i * 30, 26), 10, 0, TAU, 20,
			Color.WHITE, 1.6)
	_center_text("LEVEL %d" % int(_state["level"]), 36, 26,
		Color(1.0, 0.95, 0.65))
	if _state["players"].size() > 1:
		var p2: Dictionary = _state["players"][1]
		draw_string(font, Vector2(view.x - 260, 36),
			"%s  %06d" % ["CPU" if p2["ai"] else "P2",
				int(p2["score"])],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 28,
			Color(0.5, 0.75, 1.0))
		for i in int(p2["lives"]):
			draw_circle(Vector2(view.x - 300 - i * 30, 26),
				10, Color(0.4, 0.65, 1.0))

func _draw_player(at: Vector2, s: float, p: Dictionary) -> void:
	s *= 1.45
	var facing := float(p["facing"])
	var body := Color(0.35, 0.9, 0.45) \
		if int(p["index"]) == 0 else Color(0.4, 0.65, 1.0)
	if float(p["invuln"]) > 0.0 \
			and int(_time * 12.0) % 2 == 0:
		body.a = 0.45
	var bob := sin(_time * 9.0 + float(p["index"]) * 2.0) \
		* 1.6 * s if p["on_floor"] else 0.0
	var c := at + Vector2(0, bob)
	# Tail, wing, body with scale texture, belly, head.
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(-facing * 10, 6) * s,
		c + Vector2(-facing * 24, 12) * s,
		c + Vector2(-facing * 9, 13) * s]), body.darkened(0.25))
	var flap := sin(_time * 14.0) * 5.0 * s
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(-facing * 4, -6) * s,
		c + Vector2(-facing * 20, -16) * s
			+ Vector2(0, flap),
		c + Vector2(-facing * 2, 2) * s]),
		Color(1, 1, 1, 0.75))
	draw_texture_rect(_tex["scale_round"],
		Rect2(c - Vector2(13, 14) * s, Vector2(26, 28) * s),
		false, body)
	draw_circle(c + Vector2(facing * 3, 6) * s, 7.5 * s,
		Color(1.0, 0.97, 0.85, body.a))
	draw_circle(c + Vector2(facing * 8, -11) * s, 9.0 * s, body)
	# Horn, eye, cheek, feet.
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(facing * 4, -18) * s,
		c + Vector2(facing * 1, -27) * s,
		c + Vector2(facing * 10, -19) * s]),
		Color(1.0, 0.85, 0.4))
	draw_circle(c + Vector2(facing * 11, -12) * s, 3.4 * s,
		Color.WHITE)
	draw_circle(c + Vector2(facing * 12, -12) * s, 1.9 * s,
		Color(0.08, 0.08, 0.14))
	draw_circle(c + Vector2(facing * 14, -7) * s, 2.6 * s,
		Color(1.0, 0.6, 0.6, 0.8))
	for side in [-1.0, 1.0]:
		draw_circle(c + Vector2(side * 7, 14) * s, 4.2 * s,
			body.darkened(0.2))
	if p["state"] == "downed":
		draw_arc(c, 24.0 * s, 0, TAU, 32,
			Color(0.9, 0.97, 1.0, 0.9), 3.0)
		draw_arc(c, 24.0 * s, -PI * 0.5,
			-PI * 0.5 + TAU * clampf(
				float(p["downed_left"])
					/ Bubble.REVIVE_SECONDS, 0.0, 1.0),
			32, Color(1.0, 0.5, 0.4), 4.0)

func _draw_enemy(at: Vector2, s: float, e: Dictionary) -> void:
	s *= 1.4
	var angry: bool = e["mode"] == "angry"
	var body := Color(1.0, 0.3, 0.25) if angry \
		else Color(0.96, 0.55, 0.4)
	var dir := float(e["dir"])
	var hop := absf(sin(_time * 10.0 + at.x * 0.05)) * 3.0 * s
	var c := at - Vector2(0, hop)
	if e["kind"] == "hopper":
		for side in [-1.0, 1.0]:
			draw_line(c + Vector2(side * 5, -10) * s,
				c + Vector2(side * 8, -24) * s,
				body.darkened(0.15), 4.5 * s)
			draw_circle(c + Vector2(side * 8, -25) * s,
				4.0 * s, Color(1.0, 0.8, 0.85))
	draw_texture_rect(_tex["fur_round"],
		Rect2(c - Vector2(12, 12) * s, Vector2(24, 24) * s),
		false, body)
	draw_circle(c + Vector2(0, 5) * s, 6.5 * s,
		Color(1.0, 0.92, 0.8))
	for side in [-1.0, 1.0]:
		var eye := c + Vector2(dir * 3 + side * 5, -4) * s
		draw_circle(eye, 3.6 * s, Color.WHITE)
		draw_circle(eye + Vector2(dir * 1.4, 0) * s,
			2.0 * s, Color(0.1, 0.05, 0.05))
		if angry:
			draw_line(eye + Vector2(-4, -6) * s,
				eye + Vector2(4, -3) * s,
				Color(0.35, 0.05, 0.05), 2.4 * s)
	for side in [-1.0, 1.0]:
		draw_circle(c + Vector2(side * 7, 12) * s, 4.0 * s,
			body.darkened(0.3))

func _draw_bubble(at: Vector2, s: float, b: Dictionary) -> void:
	var trapped := int(b["trapped"]) >= 0
	var wobble := 1.0 + sin(_time * 7.0 + at.y * 0.04) * 0.05
	var r := Bubble.BUBBLE_RADIUS * s * wobble
	if trapped:
		var e: Dictionary = _state["enemies"][int(b["trapped"])]
		_draw_enemy(at, s * 0.82, e)
	draw_circle(at, r, Color(0.75, 0.92, 1.0,
		0.20 if trapped else 0.13))
	draw_arc(at, r, 0, TAU, 36,
		Color(0.85, 0.96, 1.0, 0.95), 2.6)
	draw_arc(at, r * 0.72, PI * 1.05, PI * 1.55, 16,
		Color(1, 1, 1, 0.9), 3.2)
	draw_circle(at + Vector2(-r * 0.38, -r * 0.42),
		r * 0.16, Color(1, 1, 1, 0.95))

func _draw_fruit(at: Vector2, s: float) -> void:
	s *= 1.35
	draw_circle(at, 9.0 * s, Color(0.92, 0.25, 0.3))
	draw_circle(at + Vector2(-3, -3) * s, 3.2 * s,
		Color(1, 1, 1, 0.75))
	draw_line(at + Vector2(0, -8) * s,
		at + Vector2(2, -14) * s,
		Color(0.4, 0.28, 0.16), 2.4 * s)
	draw_texture_rect(_tex["leaf"],
		Rect2(at + Vector2(2, -17) * s, Vector2(11, 7) * s),
		false, Color(0.45, 0.9, 0.45))

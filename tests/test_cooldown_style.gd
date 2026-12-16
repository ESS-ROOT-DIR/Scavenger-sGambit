extends SceneTree
## Cooldown style config audit pins (UI bundle 76a5027).
## Renders each style in a SubViewport and samples pixels:
## arc/fill/both/off must render distinct, off shows no
## cooldown color, invalid style falls back to off plainly.
## Also ESDF+WASD fallback binding and 44px touch floor.
## Run under xvfb (needs rendering):
##   xvfb-run godot --resolution 1280x720 -s tests/test_cooldown_style.gd
const TouchControls := preload("res://game/touch_controls.gd")
const InputCompliance := preload("res://game/input_compliance.gd")
const Bindings := preload("res://addons/input/bindings.gd")
const GamepadLayout := preload("res://game/gamepad_layout.gd")

var _pass := 0
var _fail := 0

func check(name: String, ok: bool) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL ", name)

func render(style: String, cd: float = 0.5, charging_alpha: float = 0.95) -> Image:
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.06, 0.09)
	bg.size = Vector2(1280, 720)
	vp.add_child(bg)
	var tc: Control = TouchControls.new()
	tc.cooldown_style = style
	tc.cooldowns = {"dash": cd, "attack": cd, "craft": cd, "skill": cd}
	tc.cooldown_charging_color = Color(1.0, 0.0, 1.0, charging_alpha)
	vp.add_child(tc)
	for i in 6:
		await process_frame
		tc.queue_redraw()
	var img := vp.get_texture().get_image()
	vp.queue_free()
	await process_frame
	return img

func region_hash(img: Image) -> int:
	# Dash button area: center (1280-370, 720-110), radius 48.
	var crop := img.get_region(Rect2i(910 - 60, 610 - 60, 120, 120))
	return hash(crop.get_data())

func color_count(img: Image, target: Color) -> int:
	var n := 0
	for y in range(550, 670):
		for x in range(850, 970):
			var px := img.get_pixel(x, y)
			var d := Vector3(px.r - target.r, px.g - target.g,
				px.b - target.b).length()
			if d < 0.45:
				n += 1
	return n

func _init() -> void:
	await process_frame
	var images := {}
	for style in ["arc", "fill", "both", "off", "bogus"]:
		images[style] = await render(style)
	var hashes := {}
	for style in images:
		hashes[style] = region_hash(images[style])
	check("arc renders distinct from fill", hashes["arc"] != hashes["fill"])
	check("both distinct from arc", hashes["both"] != hashes["arc"])
	check("both distinct from fill", hashes["both"] != hashes["fill"])
	check("off distinct from both", hashes["off"] != hashes["both"])
	var charging := Color(1.0, 0.0, 1.0, 0.95)
	check("arc shows charging color", color_count(images["arc"], charging) > 100)
	check("off shows far less charging color", color_count(images["off"], charging) * 3 < color_count(images["arc"], charging))
	check("invalid style falls back plain (== off)",
		hashes["bogus"] == hashes["off"])
	# Invalid style + ready: no ready ring, identical to off.
	var bogus_ready := await render("bogus", 1.0)
	var off_ready := await render("off", 1.0)
	var arc_ready := await render("arc", 1.0)
	check("invalid ready draws no ring (== off ready)",
		region_hash(bogus_ready) == region_hash(off_ready))
	# Off shows nothing: icon not dimmed while charging, so
	# off-charging craft area matches off-ready craft area.
	var off_charging: Image = images["off"]
	var craft := Rect2i(1170 - 60, 480 - 60, 120, 120)
	check("off icon undimmed (charging == ready)",
		hash(off_charging.get_region(craft).get_data())
		== hash(off_ready.get_region(craft).get_data()))
	var both_charging: Image = images["both"]
	check("both icon dimmed while charging (positive control)",
		hash(both_charging.get_region(craft).get_data())
		!= hash(off_ready.get_region(craft).get_data()))
	# Alpha-0 charging color falls back, cooldown still visible.
	var alpha0 := await render("arc", 0.5, 0.0)
	check("alpha-0 color falls back, charging visible",
		color_count(alpha0, Color(1.0, 0.75, 0.3, 0.95)) > 100)

	# Touch targets: diameter at smallest scale still >= 44px.
	for name in TouchControls.BUTTONS:
		var r := float(TouchControls.BUTTONS[name]["radius"])
		check(name + " target >=44px at min scale", r * 2.0 * 0.55 >= 44.0)
	for name in TouchControls.FARM_BUTTONS:
		var r := float(TouchControls.FARM_BUTTONS[name]["radius"])
		check("farm " + name + " target >=44px at min scale",
			r * 2.0 * 0.55 >= 44.0)

	# ESDF primary + WASD fallback both bind.
	InputCompliance.apply_all(Bindings.new(), GamepadLayout.new())
	var keys := {}
	for action in ["move_forward", "move_left", "move_back", "move_right"]:
		keys[action] = []
		for event in InputMap.action_get_events(action):
			if event is InputEventKey:
				keys[action].append(event.physical_keycode)
	check("ESDF up E + fallback W", KEY_E in keys["move_forward"]
		and KEY_W in keys["move_forward"])
	check("ESDF left S", KEY_S in keys["move_left"])
	check("ESDF down D", KEY_D in keys["move_back"])
	check("ESDF right F + fallback D absent (D is down)",
		KEY_F in keys["move_right"] and KEY_D not in keys["move_right"])

	print("test_cooldown_style: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)

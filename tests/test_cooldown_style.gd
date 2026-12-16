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

func render(style: String) -> Image:
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var tc: Control = TouchControls.new()
	tc.cooldown_style = style
	tc.cooldowns = {"dash": 0.5, "attack": 0.5, "craft": 0.5, "skill": 0.5}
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

func has_color(img: Image, target: Color) -> bool:
	for y in range(550, 670, 2):
		for x in range(850, 970, 2):
			var px := img.get_pixel(x, y)
			if absf(px.r - target.r) < 0.08 and absf(px.g - target.g) < 0.08 \
					and absf(px.b - target.b) < 0.08:
				return true
	return false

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
	var charging := Color(1.0, 0.75, 0.3, 0.95)
	check("arc shows charging color", has_color(images["arc"], charging))
	check("off shows no charging color", not has_color(images["off"], charging))
	check("invalid style falls back plain (== off)",
		hashes["bogus"] == hashes["off"])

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

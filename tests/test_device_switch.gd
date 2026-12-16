extends SceneTree
## Device-switch input truth: switching touch/pad/keyboard
## mid-hold leaves no stuck movement or action, last device
## wins. Positive control: simulated stuck key detected.
## Run: godot --headless -s tests/test_device_switch.gd
const TouchControls := preload("res://game/touch_controls.gd")
const AimDevice := preload("res://game/aim_device.gd")

var _pass := 0
var _fail := 0

func check(name: String, ok: bool) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL ", name)

func stuck(tc: Control) -> bool:
	return tc.attack_held or tc.interact_held or tc.stick != Vector2.ZERO

func key_event(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	return e

func _init() -> void:
	await process_frame
	var tc: Control = TouchControls.new()
	tc.size = Vector2(1280, 720)
	root.add_child(tc)
	await process_frame
	var buttons: Dictionary = tc.buttons()

	# Hold attack + move stick, then release_all (device switch).
	tc.press_at(0, buttons["attack"][0])
	tc.press_at(1, Vector2(200, 500))
	tc.drag_at(1, Vector2(280, 500), Vector2(80, 0))
	check("attack held mid-hold", tc.attack_held)
	check("stick deflected mid-hold", tc.stick != Vector2.ZERO)
	tc.release_all()
	check("release_all clears stuck action+movement", not stuck(tc))

	# Finger index reuse mid-hold: attack then same finger jump.
	tc.press_at(0, buttons["attack"][0])
	check("attack held again", tc.attack_held)
	tc.press_at(0, buttons["jump"][0])
	check("finger reuse clears attack", not tc.attack_held)

	# Normal lift still clears.
	tc.press_at(2, buttons["attack"][0])
	tc.lift(2)
	check("lift clears attack", not tc.attack_held)

	# Positive control: simulated stuck state detected.
	tc.attack_held = true
	check("stuck detector catches stuck", stuck(tc))
	tc.release_all()
	check("stuck detector clears after release", not stuck(tc))

	# Last device wins across switches mid-hold.
	var aim = AimDevice.new()
	aim.set_touch()
	aim.feed(key_event(KEY_E))
	check("keyboard wins after touch", aim.device == "keyboard")
	var pad_btn := InputEventJoypadButton.new()
	pad_btn.button_index = JOY_BUTTON_A
	pad_btn.pressed = true
	aim.feed(pad_btn)
	check("pad wins after keyboard", aim.device == "pad")
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	aim.feed(touch)
	check("touch wins after pad", aim.device == "touch")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	aim.feed(click)
	check("mouse wins after touch", aim.device == "mouse")

	print("test_device_switch: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)

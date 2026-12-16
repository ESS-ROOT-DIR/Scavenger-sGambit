extends SceneTree
## Aim device tracker pins. Positive controls: motion alone
## really leaves device alone, click really flips, key really
## flips back, jitter really ignored, real deflection flips.
## Run: godot --headless -s tests/test_aim_device.gd
const AimDevice := preload("res://game/aim_device.gd")

var _pass := 0
var _fail := 0

func check(name: String, ok: bool) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL ", name)

func motion(pos: Vector2) -> InputEventMouseMotion:
	var e := InputEventMouseMotion.new()
	e.position = pos
	return e

func click(pos: Vector2, pressed: bool = true) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = pos
	e.pressed = pressed
	return e

func key(code: Key, pressed: bool = true, echo: bool = false) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = pressed
	e.echo = echo
	return e

func axis(value: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = JOY_AXIS_RIGHT_X
	e.axis_value = value
	return e

func _init() -> void:
	var aim = AimDevice.new()
	check("starts touch", aim.device == "touch")

	# Motion alone never flips, but cursor pos tracks.
	check("motion no flip from touch", not aim.feed(motion(Vector2(10, 20)))
		and aim.device == "touch")
	check("motion updates cursor", aim.mouse_pos == Vector2(10, 20))

	# Key flips to keyboard; motion after still no flip.
	check("key flips keyboard", aim.feed(key(KEY_R))
		and aim.device == "keyboard")
	check("motion no flip from keyboard",
		not aim.feed(motion(Vector2(50, 60))) and aim.device == "keyboard")
	check("cursor still tracks", aim.mouse_pos == Vector2(50, 60))
	check("key echo no flip event", not aim.feed(key(KEY_R, true, true)))
	check("key release no flip", not aim.feed(key(KEY_R, false)))

	# Click flips to mouse; release does not unflip.
	check("click flips mouse", aim.feed(click(Vector2(70, 80)))
		and aim.device == "mouse")
	check("click pos stored", aim.mouse_pos == Vector2(70, 80))
	check("release keeps mouse", not aim.feed(click(Vector2(70, 80), false))
		and aim.device == "mouse")
	check("key flips back", aim.feed(key(KEY_E))
		and aim.device == "keyboard")

	# Pad jitter below threshold ignored, real deflection flips.
	check("axis jitter 0.1 ignored", not aim.feed(axis(0.1))
		and aim.device == "keyboard")
	check("axis jitter 0.35 boundary ignored",
		not aim.feed(axis(0.35)) and aim.device == "keyboard")
	check("axis 0.8 flips pad", aim.feed(axis(0.8))
		and aim.device == "pad")
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_A
	button.pressed = true
	aim.feed(key(KEY_E))
	check("pad button flips", aim.feed(button) and aim.device == "pad")

	# Stick look feed: small ignored, real flips.
	aim.feed(key(KEY_E))
	check("stick small ignored", not aim.feed_stick(Vector2(0.2, 0.1))
		and aim.device == "keyboard")
	check("stick real flips", aim.feed_stick(Vector2(0.9, 0.0))
		and aim.device == "pad")

	# Touch press and explicit touch attack.
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	check("screen touch flips", aim.feed(touch) and aim.device == "touch")
	aim.feed(click(Vector2.ZERO))
	aim.set_touch()
	check("set_touch flips", aim.device == "touch")

	print("test_aim_device: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)

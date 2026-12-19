extends SceneTree
## release_all across transitions: menu, countdown, death,
## scene change. Headless proves state paths; cannot prove
## phone digitizer or Micheal's confirmation (pending).
## Run: godot --headless -s tests/test_release_transitions.gd
const TouchControls := preload("res://game/touch_controls.gd")
const Bindings := preload("res://addons/input/bindings.gd")
const GamepadLayout := preload("res://game/gamepad_layout.gd")
const InputCompliance := preload("res://game/input_compliance.gd")

var _pass := 0
var _fail := 0

func check(name: String, ok: bool) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL ", name)

func held(tc: Control) -> bool:
	return tc.attack_held or tc.interact_held or tc.stick != Vector2.ZERO

func _init() -> void:
	await process_frame
	var src := FileAccess.get_file_as_string("res://game/main.gd")
	check("menu open releases", src.contains(
		"if _touch: _touch.release_all()"))
	check("countdown begin+go release",
		src.count("release_all()") >= 3)
	# Death red: _on_player_died has no release_all; held
	# attack/stick survives into death panel until menu open.
	var died := src.substr(src.find("func _on_player_died"))
	died = died.substr(0, died.find("\nfunc "))
	check("death path releases first (3050035)",
		died.contains("if _touch: _touch.release_all()"))
	# Scene change frees touch node (stuck dies with scene),
	# but InputMap held keys survive scene change.
	InputCompliance.apply_all(Bindings.new(), GamepadLayout.new())
	Input.action_press("move_forward")
	check("stuck key positive control",
		Input.get_action_strength("move_forward") > 0.0)
	Input.action_release("move_forward")
	check("stuck key cleared", Input.get_action_strength("move_forward") == 0.0)

	var tc: Control = TouchControls.new()
	tc.size = Vector2(1280, 720)
	root.add_child(tc)
	await process_frame
	var buttons: Dictionary = tc.buttons()
	for transition in ["menu", "countdown", "death-packet", "scene"]:
		tc.press_at(0, buttons["attack"][0])
		tc.press_at(1, Vector2(200, 500))
		tc.drag_at(1, Vector2(280, 500), Vector2(80, 0))
		check("%s held caught" % transition, held(tc))
		tc.release_all()
		check("%s cleared" % transition, not held(tc))

	check("focus-loss caller main", src.contains(
		"NOTIFICATION_APPLICATION_PAUSED]:\n\t\tif _touch:\n\t\t\t_touch.release_all()"))
	var farm := FileAccess.get_file_as_string("res://game/farm.gd")
	check("focus-loss caller farm", farm.contains(
		"NOTIFICATION_APPLICATION_PAUSED]:\n\t\tif touch:\n\t\t\ttouch.release_all()"))
	check("device-switch caller", src.contains("last_aim_device")
		and src.count("release_all()") >= 5)

	print("test_release_transitions: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)

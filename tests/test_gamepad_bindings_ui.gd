extends SceneTree
## Gamepad remap UI pins. Positive controls: a captured press
## really changes the applied pad action in InputMap, a
## conflict really refuses then swap really trades, cancel
## really leaves the mapping untouched, defaults really
## restore. Drives the real panel with synthetic pad events.
## Run: godot --headless -s tests/test_gamepad_bindings_ui.gd
const GamepadBindingsUI := preload("res://game/gamepad_bindings_ui.gd")
const ControlsPanel := preload("res://game/controls_panel.gd")
const GamepadLayout := preload("res://game/gamepad_layout.gd")
const Bindings := preload("res://addons/input/bindings.gd")
const InputCompliance := preload("res://game/input_compliance.gd")

var _pass := 0
var _fail := 0

func check(name: String, ok: bool) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL ", name)

func press_button(ui: Control, button: int) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = button as JoyButton
	ev.pressed = true
	ui._input(ev)

func has_joy_button(action: String, button: int) -> bool:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton and int(ev.button_index) == button:
			return true
	return false

func _init() -> void:
	var pad: RefCounted = GamepadLayout.new()
	var ui: Control = GamepadBindingsUI.new()
	root.add_child(ui)
	await process_frame
	ui.bind(pad)
	ui.open()
	await process_frame
	check("panel open", ui.visible)
	check("defaults jump A", pad.control_for("jump") == "a")

	# Positive control: capture D-Left (unbound) for jump.
	ui.start_capture("jump")
	check("waiting jump", ui.waiting_action() == "jump")
	press_button(ui, JOY_BUTTON_DPAD_LEFT)
	check("jump remapped to dpad_left", pad.control_for("jump") == "dpad_left")
	check("capture ended", ui.waiting_action() == "")
	InputCompliance.apply_all(Bindings.new(), pad)
	check("applied jump is D-Left in InputMap",
		has_joy_button("jump", JOY_BUTTON_DPAD_LEFT))
	check("applied jump no longer A", not has_joy_button("jump", JOY_BUTTON_A))

	# Conflict: B already drives dash. Refuse, change nothing.
	ui.start_capture("jump")
	press_button(ui, JOY_BUTTON_B)
	check("conflict refused, jump still dpad_left", pad.control_for("jump") == "dpad_left")
	check("conflict refused, dash still b", pad.control_for("dash") == "b")
	check("conflict shown plainly", "dash" in ui.feedback_text())
	check("swap offered", ui.find_child("Swap", true, false).visible)
	# Swap trades the two.
	ui._confirm_swap()
	check("swap jump to b", pad.control_for("jump") == "b")
	check("swap dash to dpad_left", pad.control_for("dash") == "dpad_left")
	InputCompliance.apply_all(Bindings.new(), pad)
	check("applied swap jump B", has_joy_button("jump", JOY_BUTTON_B))
	check("applied swap dash D-Left", has_joy_button("dash", JOY_BUTTON_DPAD_LEFT))

	# Cancel: Esc and Cancel button both leave mapping untouched.
	ui.start_capture("attack")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	ui._input(esc)
	check("esc cancel ends capture", ui.waiting_action() == "")
	check("esc cancel untouched attack rt", pad.control_for("attack") == "rt")
	ui.start_capture("attack")
	ui.cancel_capture()
	check("button cancel untouched attack rt", pad.control_for("attack") == "rt")
	check("cancel feedback plain", "Nothing changed" in ui.feedback_text())

	# Trigger capture: pull LT for attack.
	ui.start_capture("attack")
	var trig := InputEventJoypadMotion.new()
	trig.axis = JOY_AXIS_TRIGGER_LEFT
	trig.axis_value = 0.9
	ui._input(trig)
	check("trigger capture attack lt", pad.control_for("attack") == "lt")
	# A half pull does not capture.
	ui.start_capture("attack")
	var half := InputEventJoypadMotion.new()
	half.axis = JOY_AXIS_TRIGGER_RIGHT
	half.axis_value = 0.3
	ui._input(half)
	check("half pull no capture", ui.waiting_action() == "attack"
		and pad.control_for("attack") == "lt")
	ui.cancel_capture()

	# Deadzone slider path.
	ui._on_deadzone_changed(0.3)
	check("deadzone set", is_equal_approx(pad.deadzone_inner, 0.3))

	# Defaults restore everything, applied too.
	ui.reset_defaults()
	check("defaults jump a", pad.control_for("jump") == "a")
	check("defaults dash b", pad.control_for("dash") == "b")
	check("defaults attack rt", pad.control_for("attack") == "rt")
	check("defaults deadzone", is_equal_approx(
		pad.deadzone_inner, GamepadLayout.DEADZONE_INNER_DEFAULT))
	InputCompliance.apply_all(Bindings.new(), pad)
	check("applied defaults jump A", has_joy_button("jump", JOY_BUTTON_A))

	# Persistence: saved file reloads the same mapping.
	ui.start_capture("jump")
	press_button(ui, JOY_BUTTON_DPAD_RIGHT)
	var loaded: RefCounted = InputCompliance.load_pad()
	check("persisted jump dpad_right reloads", loaded.control_for("jump") == "dpad_right")
	ui.reset_defaults()

	# Controls wrapper: tabs switch, one visible at a time.
	var panel: Control = ControlsPanel.new()
	root.add_child(panel)
	await process_frame
	panel.bind(Bindings.new(), pad)
	panel.open()
	await process_frame
	check("wrapper keyboard first", panel.current_tab() == "keyboard"
		and panel.keyboard_ui().visible and not panel.gamepad_ui().visible)
	panel.show_tab("gamepad")
	await process_frame
	check("wrapper gamepad tab", panel.current_tab() == "gamepad"
		and panel.gamepad_ui().visible and not panel.keyboard_ui().visible)
	panel.show_tab("keyboard")
	check("wrapper back to keyboard", panel.keyboard_ui().visible
		and not panel.gamepad_ui().visible)

	print("test_gamepad_bindings_ui: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)

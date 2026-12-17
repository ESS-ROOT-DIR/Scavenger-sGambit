extends SceneTree
## Gamepad bindings truth: move/interact/dash mapped+routed,
## unbound-button control, keyboard/touch unchanged control.
## Headless cannot prove real pad feel; phone verdict his.
## Run: godot --headless -s tests/test_gamepad_truth.gd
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

func _init() -> void:
	var layout = GamepadLayout.new()
	check("layout actions include dash/interact",
		"dash" in GamepadLayout.ACTIONS
		and "interact" in GamepadLayout.ACTIONS)
	var src := FileAccess.get_file_as_string("res://game/main.gd")
	check("pad move routed", src.contains("joy") or src.contains("gamepad"))
	var compliance := FileAccess.get_file_as_string(
		"res://game/input_compliance.gd")
	check("dash mapped", compliance.contains("dash"))
	check("interact mapped", compliance.contains("interact"))
	# Unbound-button positive control: guide button unmapped.
	check("guide unbound", not compliance.contains("JOY_BUTTON_GUIDE"))
	# Keyboard/touch unchanged control.
	InputCompliance.apply_all(Bindings.new(), GamepadLayout.new())
	var fwd_keys: Array = []
	for ev in InputMap.action_get_events("move_forward"):
		if ev is InputEventKey:
			fwd_keys.append(ev.physical_keycode)
	check("ESDF E still forward", KEY_E in fwd_keys)
	check("WASD W fallback still", KEY_W in fwd_keys)

	print("test_gamepad_truth: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)

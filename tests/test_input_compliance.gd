extends SceneTree
## Input compliance pins: ESDF primary, WASD fallback where
## free, configurable bindings applied live, pad + mouse +
## touch-schema parity, modal gate. Positive controls: a
## rebind really moves the InputMap key, a pad remap conflict
## really refuses and swap really trades.
## Run: godot --headless -s tests/test_input_compliance.gd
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

func keys_of(action: String) -> Array:
	var out: Array = []
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			out.append(int(ev.physical_keycode))
	return out

func has_joy_button(action: String, button: int) -> bool:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton and int(ev.button_index) == button:
			return true
	return false

func has_joy_axis(action: String, axis: int, sign: float) -> bool:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadMotion and int(ev.axis) == axis \
				and signf(ev.axis_value) == sign:
			return true
	return false

func _init() -> void:
	var bindings: Resource = Bindings.new()
	var pad: RefCounted = GamepadLayout.new()
	InputCompliance.apply_all(bindings, pad)

	# ESDF primary, WASD fallback only where free.
	check("forward E+W+Up", keys_of("move_forward") == [KEY_E, KEY_W, KEY_UP])
	check("back D+Down, no S (S is ESDF-left)", keys_of("move_back") == [KEY_D, KEY_DOWN])
	check("left S+A+Left", keys_of("move_left") == [KEY_S, KEY_A, KEY_LEFT])
	check("right F+Right, no D (D is ESDF-back)", keys_of("move_right") == [KEY_F, KEY_RIGHT])
	check("jump Space", keys_of("jump") == [KEY_SPACE])
	check("attack R", keys_of("attack") == [KEY_R])
	check("interact G", keys_of("interact") == [KEY_G])
	check("craft C", keys_of("craft") == [KEY_C])
	check("bag B", keys_of("bag") == [KEY_B])
	check("pause Esc+P", keys_of("pause") == [KEY_ESCAPE, KEY_P])
	check("skills K via secondary", keys_of("skills") == [KEY_K])
	check("shards T", keys_of("shards") == [KEY_T])
	check("no weapon cycle action", not InputCompliance.SCHEMA.has("hotbar_cycle")
		and not InputCompliance.SCHEMA.has("hotbar_prev"))

	# Every schema action exists; no dead action.
	for action in InputCompliance.SCHEMA:
		check("action exists " + action, InputMap.has_action(action)
			and InputMap.action_get_events(action).size() > 0)

	# Mouse: left button attacks.
	var mouse_attack := false
	for ev in InputMap.action_get_events("attack"):
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			mouse_attack = true
	check("mouse left attacks", mouse_attack)

	# Pad defaults land as joy events; left stick axes move.
	check("pad jump A", has_joy_button("jump", JOY_BUTTON_A))
	check("pad dash B", has_joy_button("dash", JOY_BUTTON_B))
	check("pad interact X", has_joy_button("interact", JOY_BUTTON_X))
	check("pad pause Start", has_joy_button("pause", JOY_BUTTON_START))
	check("pad attack RT axis", has_joy_axis("attack", JOY_AXIS_TRIGGER_RIGHT, 1.0))
	check("stick forward axis", has_joy_axis("move_forward", JOY_AXIS_LEFT_Y, -1.0))
	check("stick right axis", has_joy_axis("move_right", JOY_AXIS_LEFT_X, 1.0))
	check("deadzone set", is_equal_approx(
		InputMap.action_get_deadzone("move_forward"), InputCompliance.DEADZONE))

	# Positive control: rebind jump Space -> J, apply, key moves.
	bindings.rebind("jump", KEY_J)
	InputCompliance.apply_all(bindings, pad)
	check("rebind jump to J applied", keys_of("jump") == [KEY_J])
	# Rebind ESDF-left away: WASD S-back fallback fills in.
	bindings.rebind("move_left", KEY_Z)
	InputCompliance.apply_all(bindings, pad)
	check("left rebound Z+A+Left", keys_of("move_left") == [KEY_Z, KEY_A, KEY_LEFT])
	check("S fallback now back", KEY_S in keys_of("move_back"))
	bindings.rebind("jump", KEY_SPACE)
	bindings.rebind("move_left", KEY_S)

	# Persistence roundtrip through a temp path.
	var path := "user://test_bindings_roundtrip.json"
	bindings.rebind("attack", KEY_H)
	check("bindings save", bindings.save(path))
	var loaded: Resource = Bindings.new()
	check("bindings load", loaded.load_bindings(path))
	check("attack H persisted", int(loaded.key("attack")) == KEY_H)
	bindings.rebind("attack", KEY_R)

	# Pad remap: conflict refuses, swap trades, apply follows.
	var refused: Dictionary = pad.remap("jump", "b")
	check("pad conflict refused", not bool(refused["ok"])
		and str(refused["conflict_with"]) == "dash")
	check("pad unchanged after refusal", pad.control_for("jump") == "a")
	var swapped: Dictionary = pad.remap("jump", "b", true)
	check("pad swap ok", bool(swapped["ok"])
		and pad.control_for("jump") == "b"
		and pad.control_for("dash") == "a")
	InputCompliance.apply_all(bindings, pad)
	check("pad swap applied to InputMap", has_joy_button("jump", JOY_BUTTON_B))
	pad.reset_bindings()
	InputCompliance.apply_all(bindings, pad)
	check("pad reset applied", has_joy_button("jump", JOY_BUTTON_A))

	# Modal gate: nothing gameplay while panel/bindings open.
	check("gate open when clear", InputCompliance.gameplay_allowed(false, false))
	check("gate shut panel", not InputCompliance.gameplay_allowed(true, false))
	check("gate shut bindings", not InputCompliance.gameplay_allowed(false, true))
	check("gate shut both", not InputCompliance.gameplay_allowed(true, true))

	print("test_input_compliance: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)

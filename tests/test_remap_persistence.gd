extends SceneTree
## Remap persistence truth: keyboard + gamepad remaps survive
## save/load, conflicts detected/refused, reset restores
## ESDF+WASD fallback, corrupted binds fail validation.
## Run: godot --headless -s tests/test_remap_persistence.gd
const Bindings := preload("res://addons/input/bindings.gd")
const GamepadLayout := preload("res://game/gamepad_layout.gd")
const InputCompliance := preload("res://game/input_compliance.gd")

var _pass := 0
var _fail := 0
const TMP := "user://bindings_test.json"

func check(name: String, ok: bool) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL ", name)

func keys_of(action: String) -> Array:
	var out := []
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			out.append(event.physical_keycode)
	return out

func _init() -> void:
	# Keyboard remap round trip.
	var b = Bindings.new()
	b.rebind("jump", KEY_J)
	b.rebind("attack", KEY_T)
	check("keyboard save ok", b.save(TMP))
	var b2 = Bindings.new()
	check("keyboard load ok", b2.load_bindings(TMP))
	check("jump remap survives", b2.key("jump") == KEY_J)
	check("attack remap survives", b2.key("attack") == KEY_T)
	check("untouched ESDF survives", b2.key("move_up") == KEY_E
		and b2.key("move_left") == KEY_S)

	# Gamepad remap round trip through dict + file helpers.
	var pad = GamepadLayout.new()
	var free_control := ""
	for control in GamepadLayout.CONTROLS:
		if pad.action_for(control) == "":
			free_control = control
			break
	var result: Dictionary = pad.remap("jump", free_control)
	check("pad remap ok", result["ok"])
	var pad2 = GamepadLayout.new()
	pad2.from_dict(pad.to_dict())
	check("pad remap survives", pad2.control_for("jump") == free_control)

	# Conflict detected and refused, nothing changes.
	var conflict: Dictionary = pad.remap("dash", free_control)
	check("pad conflict refused", not conflict["ok"]
		and conflict["reason"] == "conflict"
		and conflict["conflict_with"] == "jump")
	check("conflict changed nothing",
		pad.control_for("dash") != free_control)
	var kb_conflict: Array = b.validate()
	check("keyboard duplicate-free validates", kb_conflict.is_empty())
	b.rebind("dash", KEY_J)  # jump already J
	check("keyboard conflict detected", not b.validate().is_empty())

	# Corrupted binds fail validation / sanitize on load.
	var f := FileAccess.open(TMP, FileAccess.WRITE)
	f.store_string(JSON.stringify({"jump": 99999999, "attack": KEY_J,
		"dash": KEY_J, "move_up": KEY_E}))
	f.close()
	var b3 = Bindings.new()
	b3.load_bindings(TMP)
	check("corrupt keycode rejected to default",
		b3.key("jump") == KEY_SPACE)
	check("duplicate on load sanitized", b3.validate().is_empty())
	var pad3 = GamepadLayout.new()
	pad3.from_dict({"bindings": {"jump": "bogus_control",
		"dash": "a", "attack": "a"}})
	var seen := {}
	var dup := false
	for action in GamepadLayout.ACTIONS:
		var c: String = pad3.control_for(action)
		if seen.has(c):
			dup = true
		seen[c] = action
	check("pad corrupt/duplicate sanitized", not dup)

	# Reset restores ESDF + WASD fallback in live InputMap.
	b.reset()
	pad.reset_bindings()
	InputCompliance.apply_all(b, pad)
	check("reset ESDF forward E+W fallback",
		keys_of("move_forward") == [KEY_E, KEY_W, KEY_UP])
	check("reset ESDF left S + A fallback",
		KEY_S in keys_of("move_left") and KEY_A in keys_of("move_left"))
	check("reset jump Space", b.key("jump") == KEY_SPACE)
	check("reset pad jump default",
		pad.control_for("jump") == GamepadLayout.DEFAULT_BINDINGS["jump"])

	print("test_remap_persistence: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)

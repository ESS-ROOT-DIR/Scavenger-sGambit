extends SceneTree
## Pins for the pure gamepad mapping.
## Positive controls included: inside deadzone is actually zero,
## full tilt is actually 1.0, remap conflict actually flagged.
## Run: godot --headless --fixed-fps 60 -s tests/test_gamepad_layout.gd

const GamepadLayout := preload("res://game/gamepad_layout.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var pad = GamepadLayout.new()

	# Defaults cover the existing actions, no duplicate controls.
	check("defaults cover actions",
		pad.control_for("interact") == "x" and pad.control_for("bag") == "back"
		and pad.control_for("craft") == "y" and pad.control_for("pause") == "start"
		and pad.control_for("skills") == "dpad_up"
		and pad.control_for("shards") == "dpad_down"
		and pad.control_for("hotbar_prev") == ""
		and pad.control_for("hotbar_next") == ""
		and pad.control_for("attack") == "rt" and pad.control_for("jump") == "a")
	var seen := {}
	var dupes := false
	for action in GamepadLayout.ACTIONS:
		var control: String = pad.control_for(action)
		if seen.has(control):
			dupes = true
		seen[control] = action
	check("default bindings have no duplicates", not dupes, seen)
	check("engine indices as data",
		GamepadLayout.BUTTON_INDEX["a"] == 0
		and GamepadLayout.BUTTON_INDEX["start"] == 6
		and GamepadLayout.AXIS_INDEX["rt"] == 5
		and GamepadLayout.AXIS_INDEX["left_x"] == 0)

	# ESDF parity table pins shipped keys, proposed marked.
	var kb: Dictionary = GamepadLayout.KEYBOARD
	check("ESDF shipped movement keys",
		kb.move_forward.keys[0] == "E" and kb.move_left.keys[0] == "S"
		and kb.move_back.keys[0] == "D" and kb.move_right.keys[0] == "F"
		and kb.move_forward.shipped and kb.move_right.shipped)
	check("shipped action keys",
		kb.jump.keys == ["Space"] and kb.dash.keys == ["Shift"]
		and kb.interact.keys == ["G"] and kb.craft.keys == ["C"]
		and kb.attack.keys == ["R"] and not kb.has("hotbar_cycle"))
	check("proposed parity keys marked unshipped",
		not kb.bag.shipped and not kb.pause.shipped
		and not kb.skills.shipped and not kb.shards.shipped)
	check("flag: S bound to back and left in shipped table",
		"S" in kb.move_back.keys and "S" in kb.move_left.keys)

	# Positive controls: deadzone zero inside, 1.0 at full tilt,
	# direction preserved, curve monotonic through the band.
	check("inside deadzone is exactly zero",
		pad.move_vector(Vector2(0.1, 0.05)) == Vector2.ZERO
		and pad.move_vector(Vector2(0.18, 0)) == Vector2.ZERO)
	check("full tilt is exactly 1.0",
		is_equal_approx(pad.move_vector(Vector2(1, 0)).length(), 1.0)
		and is_equal_approx(pad.move_vector(Vector2(0.8, 0.6)).length(), 1.0),
		pad.move_vector(Vector2(0.8, 0.6)))
	var diag: Vector2 = pad.move_vector(Vector2(0.5, 0.5))
	check("deadzone preserves direction",
		is_equal_approx(diag.x, diag.y) and diag.length() > 0.0
		and diag.length() < 1.0, diag)
	var prev := -1.0
	var monotonic := true
	for i in range(19, 101, 9):
		var mag: float = pad.move_vector(Vector2(i / 100.0, 0)).length()
		if mag < prev:
			monotonic = false
		prev = mag
	check("curve monotonic through band", monotonic)
	check("look stick uses same deadzone",
		pad.look_vector(Vector2(0.05, 0)) == Vector2.ZERO
		and is_equal_approx(pad.look_vector(Vector2(0, 1)).length(), 1.0))
	var dz: Dictionary = pad.set_deadzone(2.0, 0.1, 99.0)
	check("deadzone settings clamp sane",
		dz.inner == 0.9 and dz.outer > dz.inner and dz.curve == 4.0, dz)
	pad.reset_bindings()

	# Positive control: remap conflict flagged, nothing changes.
	var out: Dictionary = pad.remap("jump", "x")
	check("remap conflict flagged with owner",
		not out.ok and out.reason == "conflict"
		and out.conflict_with == "interact"
		and pad.control_for("jump") == "a"
		and pad.control_for("interact") == "x", out)
	out = pad.remap("jump", "x", true)
	check("remap swap trades bindings",
		out.ok and pad.control_for("jump") == "x"
		and pad.control_for("interact") == "a"
		and out.apply.swapped_action == "interact", out)
	pad.reset_bindings()
	out = pad.remap("dash", "left_stick_click")
	check("remap free control lands with apply data",
		out.ok and pad.control_for("dash") == "left_stick_click"
		and out.apply.button_index == 7 and out.old == "b", out)
	out = pad.remap("fly", "a")
	check("remap unknown action refused",
		not out.ok and out.reason == "unknown_action", out)
	out = pad.remap("jump", "paddle")
	check("remap unknown control refused unchanged",
		not out.ok and out.reason == "unknown_control"
		and pad.control_for("jump") == "a", out)
	check("action_for reverse lookup", pad.action_for("rt") == "attack"
		and pad.action_for("guide") == "")

	# Serialize round trip and sanitizing load.
	pad.set_deadzone(0.25, 0.9, 2.0)
	var saved: Dictionary = pad.to_dict()
	var restored = GamepadLayout.new()
	restored.from_dict(saved)
	check("round trip restores bindings and deadzone",
		restored.bindings == pad.bindings
		and restored.deadzone_inner == 0.25 and restored.curve == 2.0, saved)
	restored.from_dict({"bindings": {"jump": "x", "interact": "x",
		"craft": "paddle", "fly": "a"}, "deadzone_inner": 5.0,
		"deadzone_outer": 0.2, "curve": 0.0})
	check("load sanitizes dupes and unknowns",
		restored.control_for("jump") == "x"
		and restored.control_for("interact") == "a"  # dupe reset path
		and restored.control_for("craft") == "y"
		and restored.deadzone_inner == 0.9
		and restored.deadzone_outer > restored.deadzone_inner
		and restored.curve == 0.25, restored.to_dict())
	restored.from_dict(null)
	check("load malformed restores defaults",
		restored.bindings == GamepadLayout.DEFAULT_BINDINGS
		and restored.deadzone_inner == 0.18)

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

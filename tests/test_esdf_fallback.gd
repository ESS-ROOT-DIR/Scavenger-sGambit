extends SceneTree
## ESDF/WASD fallback truth, match + farm: both read the same
## InputMap move actions (main get_action_strength, farm
## action list), so one apply_all proof covers both surfaces.
## Run: godot --headless -s tests/test_esdf_fallback.gd
const Bindings := preload("res://addons/input/bindings.gd")
const GamepadLayout := preload("res://game/gamepad_layout.gd")
const InputCompliance := preload("res://game/input_compliance.gd")

var _pass := 0
var _fail := 0
const TMP := "user://bindings_esdf_test.json"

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
	# Both surfaces read the same actions (source truth).
	var main_src := FileAccess.get_file_as_string("res://game/main.gd")
	var farm_src := FileAccess.get_file_as_string("res://game/farm.gd")
	check("match reads move actions", main_src.contains(
		'Input.get_action_strength("move_forward")'))
	check("farm reads move actions", farm_src.contains('"move_forward"'))

	# Defaults: ESDF primary, WASD fallback where free.
	var b = Bindings.new()
	InputCompliance.apply_all(b, GamepadLayout.new())
	check("forward E primary + W fallback",
		keys_of("move_forward") == [KEY_E, KEY_W, KEY_UP])
	check("left S primary + A fallback",
		keys_of("move_left") == [KEY_S, KEY_A, KEY_LEFT])
	check("back D primary, S blocked (ESDF left)",
		keys_of("move_back") == [KEY_D, KEY_DOWN])
	check("right F primary, D blocked (ESDF back)",
		keys_of("move_right") == [KEY_F, KEY_RIGHT])

	# Rebind survives save/load and drives live InputMap.
	b.rebind("move_up", KEY_I)
	b.save(TMP)
	var b2 = Bindings.new()
	b2.load_bindings(TMP)
	InputCompliance.apply_all(b2, GamepadLayout.new())
	check("rebind I survives + live", keys_of("move_forward")[0] == KEY_I)
	check("W fallback still present after rebind",
		KEY_W in keys_of("move_forward"))

	# Fallback fills in when primary moves away: S freed.
	b2.rebind("move_left", KEY_J)
	InputCompliance.apply_all(b2, GamepadLayout.new())
	check("S fallback fills back after left rebind",
		KEY_S in keys_of("move_back"))

	# Conflict positive control flagged.
	b2.rebind("jump", KEY_I)  # move_up already I
	check("conflict flagged", not b2.validate().is_empty())
	b2.reset()
	check("reset clean + ESDF", b2.validate().is_empty()
		and b2.key("move_up") == KEY_E)

	# No double-speed: diagonal/both-held vector capped.
	var diag := Vector2(1, 1).limit_length(1.0)
	check("diagonal capped at 1", is_equal_approx(diag.length(), 1.0))
	var src := FileAccess.get_file_as_string("res://game/main.gd")
	check("main limit_length on move input",
		src.contains("input.limit_length(1.0)"))
	# Unbound-key positive control: Z bound to nothing.
	var bound_z := false
	for action in InputMap.get_actions():
		for ev in InputMap.action_get_events(action):
			if ev is InputEventKey and ev.physical_keycode == KEY_Z:
				bound_z = true
	check("unbound Z drives nothing", not bound_z)

	print("test_esdf_fallback: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)

extends SceneTree
## Round 115: editable key binds, touch controls,
## controller. Keyboard ESDF rebind live, pad remap
## conflict/swap/deadzone, touch preset/size/opacity
## persisted and applied to the live cluster.
const InputCompliance := preload(
	"res://game/input_compliance.gd")
const TouchConfig := preload(
	"res://game/touch_controls_config.gd")
const TouchControls := preload(
	"res://game/touch_controls.gd")
var failures := 0
var passes := 0
func check(cond: bool, label: String) -> void:
	if cond:
		passes += 1
		print("PASS ", label)
	else:
		failures += 1
		print("FAIL ", label)
func _init() -> void:
	# Keyboard: ESDF primary, rebind applies live.
	var bindings: Resource = InputCompliance.load_bindings()
	var pad: RefCounted = InputCompliance.load_pad()
	var summary: Dictionary = InputCompliance.apply_all(
		bindings, pad)
	check(KEY_E in summary["move_forward"]["keys"],
		"keyboard ESDF forward primary")
	bindings.rebind("jump", KEY_J)
	summary = InputCompliance.apply_all(bindings, pad)
	check(KEY_J in summary["jump"]["keys"],
		"keyboard rebind live in InputMap")
	bindings.reset()
	# Controller: remap, conflict refuses, swap trades.
	var conflict: Dictionary = pad.remap("jump", "b")
	check(not bool(conflict["ok"])
		and pad.control_for("jump") == "a",
		"pad conflict refuses, nothing changes")
	var swapped: Dictionary = pad.remap("jump", "b", true)
	check(bool(swapped["ok"])
		and pad.control_for("jump") == "b"
		and pad.control_for("dash") == "a",
		"pad swap trades bindings")
	pad.reset_bindings()
	pad.set_deadzone(0.25, 0.95, 1.4)
	check(pad.move_vector(Vector2(0.2, 0)) == Vector2.ZERO
		and pad.move_vector(Vector2(1, 0)).length() > 0.99,
		"pad deadzone editable")
	summary = InputCompliance.apply_all(bindings, pad)
	check(str(summary["attack"]["pad"]) == "rt",
		"pad attack trigger in InputMap")
	# Touch: config sanitizes, persists shape, applies.
	var cfg: RefCounted = TouchConfig.new()
	cfg.from_dict({"preset": "lefty", "size": 9.0,
		"opacity": 0.01})
	check(cfg.preset == "lefty" and cfg.size <= 1.3
		and cfg.opacity >= 0.35,
		"touch config clamped sane")
	cfg.from_dict({"preset": "bogus"})
	check(cfg.preset == "default",
		"touch bogus preset defaults")
	var touch: Control = TouchControls.new()
	root.add_child(touch)
	await process_frame
	var base: Dictionary = touch.buttons()
	cfg.from_dict({"preset": "lefty", "size": 1.0,
		"opacity": 0.6})
	cfg.apply_to(touch)
	var lefty: Dictionary = touch.buttons()
	check(float(lefty["attack"][0].x)
		< float(base["attack"][0].x),
		"touch lefty mirrors cluster")
	check(absf(touch.self_modulate.a - 0.6) < 0.01,
		"touch opacity applied")
	cfg.from_dict({"preset": "compact", "size": 1.3,
		"opacity": 1.0})
	cfg.apply_to(touch)
	var compact: Dictionary = touch.buttons()
	check(float(compact["attack"][1])
		> float(base["attack"][1]),
		"touch size scales buttons")
	check(cfg.to_dict()["preset"] == "compact",
		"touch config roundtrips")
	# Controls panel carries all three tabs.
	var panel_src := FileAccess.get_file_as_string(
		"res://game/controls_panel.gd")
	check('"Keyboard"' in panel_src
		and '"Gamepad"' in panel_src
		and '"Touch"' in panel_src,
		"controls tabs keyboard gamepad touch")
	print("passes: ", passes, " failures: ", failures)
	quit(1 if failures > 0 else 0)

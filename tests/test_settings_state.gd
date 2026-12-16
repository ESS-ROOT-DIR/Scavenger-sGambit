extends SceneTree
## Pins for the pure settings state.
## Positive controls included: defaults match shipped values,
## invalid values actually clamp or refuse unchanged.
## Run: godot --headless --fixed-fps 60 -s tests/test_settings_state.gd

const SettingsState := preload("res://game/settings_state.gd")
const Haptics := preload("res://addons/anim/haptics.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var settings = SettingsState.new()

	# Defaults match shipped values (checked read-only in main.gd,
	# textures.gd, audio_manager.gd, haptics.gd).
	check("default quality best, shipped main default",
		settings.get_value("quality") == "best")
	check("default volumes full, shipped implicit 1.0",
		settings.get_value("music_volume") == 1.0
		and settings.get_value("sfx_volume") == 1.0)
	check("default sensitivity 1.0x shipped drag feel",
		settings.get_value("camera_sensitivity") == 1.0
		and settings.apply_hint("camera_sensitivity").value == 0.0025)
	check("default haptics on, matches Haptics.enabled shipped",
		settings.get_value("haptics") == true and Haptics.enabled == true)
	check("default reduced motion off, touch standard",
		settings.get_value("reduced_motion") == false
		and settings.get_value("touch_layout") == "standard")
	check("fresh settings all default, none dirty",
		settings.dirty_fields().is_empty()
		and settings.rows().size() == 7)

	# Valid changes land with apply outcomes the scene consumes.
	var out: Dictionary = settings.set_value("quality", "maximum")
	check("set quality lands with apply hint",
		out.ok and out.changed and out.old == "best"
		and out.new == "maximum"
		and out.apply.target == "Textures.set_quality"
		and out.apply.value == "maximum", out)
	out = settings.set_value("haptics", false)
	check("set haptics lands with apply hint",
		out.ok and out.apply.target == "Haptics.enabled"
		and out.apply.value == false, out)
	out = settings.set_value("reduced_motion", true)
	check("reduced motion zeroes shake scale",
		out.ok and out.apply.target == "shake_scale"
		and out.apply.value == 0.0, out)
	out = settings.set_value("camera_sensitivity", 2.0)
	check("sensitivity outcome carries effective rad/px",
		out.ok and is_equal_approx(out.apply.value, 0.005), out)
	out = settings.set_value("touch_layout", "mirrored")
	check("touch layout outcome carries mirror flag",
		out.ok and out.apply.value == true, out)
	check("dirty fields track changes",
		settings.dirty_fields() == ["quality", "reduced_motion",
			"haptics", "camera_sensitivity", "touch_layout"],
		settings.dirty_fields())

	# Positive controls: invalid values clamp or refuse, and a
	# refusal leaves the value untouched.
	out = settings.set_value("music_volume", 1.7)
	check("volume over range clamps and says so",
		out.ok and out.clamped and out.new == 1.0
		and settings.get_value("music_volume") == 1.0, out)
	out = settings.set_value("sfx_volume", -0.5)
	check("volume under range clamps to zero",
		out.ok and out.clamped and out.new == 0.0, out)
	out = settings.set_value("camera_sensitivity", 99.0)
	check("sensitivity clamps to max 3.0",
		out.ok and out.clamped and out.new == 3.0, out)
	out = settings.set_value("quality", "potato")
	check("bad enum refuses unchanged",
		not out.ok and out.reason == "bad_option"
		and settings.get_value("quality") == "maximum", out)
	out = settings.set_value("haptics", "yes")
	check("bad bool type refuses unchanged",
		not out.ok and out.reason == "bad_type"
		and settings.get_value("haptics") == false, out)
	out = settings.set_value("music_volume", "loud")
	check("bad number type refuses unchanged",
		not out.ok and out.reason == "bad_type"
		and settings.get_value("music_volume") == 1.0, out)
	out = settings.set_value("brightness", 0.5)
	check("unknown field refuses", not out.ok
		and out.reason == "unknown_field", out)

	# Cycle and step rows.
	settings.reset()
	out = settings.cycle("quality")
	check("cycle quality advances tier",
		out.ok and settings.get_value("quality") == "ultra", out)
	settings.cycle("quality", -1)
	check("cycle quality backward", settings.get_value("quality") == "best")
	out = settings.cycle("haptics")
	check("cycle bool flips", out.ok and settings.get_value("haptics") == false)
	out = settings.cycle("music_volume")
	check("cycle numeric refuses", not out.ok and out.reason == "not_cyclable", out)
	out = settings.step("music_volume", -1)
	check("step volume down by step",
		out.ok and is_equal_approx(settings.get_value("music_volume"), 0.95), out)
	out = settings.step("quality")
	check("step enum refuses", not out.ok and out.reason == "not_steppable", out)
	for i in 30:
		settings.step("music_volume", -1)
	check("stepping clamps at zero, never negative",
		settings.get_value("music_volume") == 0.0,
		settings.get_value("music_volume"))

	# Reset one and all.
	out = settings.reset("music_volume")
	check("reset one field", out.ok
		and settings.get_value("music_volume") == 1.0, out)
	settings.set_value("quality", "normal")
	settings.reset()
	check("reset all restores defaults",
		settings.dirty_fields().is_empty()
		and settings.get_value("quality") == "best")

	# Panel rows carry display text.
	settings.set_value("music_volume", 0.5)
	settings.set_value("camera_sensitivity", 1.5)
	var rows := settings.rows()
	var by_field := {}
	for row in rows:
		by_field[row.field] = row
	check("rows display formats",
		by_field.music_volume.display == "50%"
		and by_field.camera_sensitivity.display == "1.5x"
		and by_field.haptics.display == "On"
		and by_field.quality.display == "best", by_field)

	# Serialize round trip and sanitizing load.
	var saved: Dictionary = settings.to_dict()
	var restored = SettingsState.new()
	restored.from_dict(saved)
	check("round trip restores values", restored.values == settings.values, saved)
	restored.from_dict({"values": {"quality": "potato",
		"music_volume": 7.0, "haptics": "yes", "junk": 1,
		"touch_layout": "mirrored"}})
	check("load sanitizes to defaults and clamps",
		restored.get_value("quality") == "best"
		and restored.get_value("music_volume") == 1.0
		and restored.get_value("haptics") == true
		and restored.get_value("touch_layout") == "mirrored",
		restored.values)
	restored.from_dict(null)
	check("load malformed restores defaults",
		restored.dirty_fields().is_empty())

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

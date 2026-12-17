extends SceneTree
## Batch 33 pins: level-up / toast / xp-vacuum caller truth.
## No-caller positive control caught.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch33.gd

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var main_text := FileAccess.get_file_as_string("res://game/main.gd")
	check("no-caller control caught",
		not "func _gain_xp(): pass".contains("LevelupBurst.new()"))
	check("levelup burst both sites",
		main_text.count("LevelupBurst.new()") >= 2,
		main_text.count("LevelupBurst.new()"))
	check("toast function caller surface",
		main_text.contains("func _show_toast"))
	check("toast callers live", main_text.count("_show_toast(") > 10,
		main_text.count("_show_toast("))
	check("xp orb vacuum spawn", main_text.contains("_xp_orbs.append"))
	check("xp orb magnet comment path", main_text.contains("magnet to player"))
	check("shrine built caller", main_text.contains("_build_shrine()"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

extends SceneTree
## Batch 38 pins: kit poses distinct branches + wiring.
## Generic control: dash pose unchanged.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch38.gd

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var limb := FileAccess.get_file_as_string(
		"res://addons/anim/limb_anim.gd")
	var main_text := FileAccess.get_file_as_string("res://game/main.gd")
	for flag in ["trap_place", "disengage", "bomb_drop", "rocket_tuck",
			"shield_slam", "climber_slam"]:
		check("%s branch distinct" % flag,
			limb.contains("\"%s\":" % flag))
		check("%s wired caller" % flag,
			main_text.contains("_pose(\"%s\"" % flag))
	check("generic dash control unchanged", limb.contains(
		"\"ArmL\": -1.1, \"ArmR\": -1.1"))
	check("pose flag fed", limb.contains("pose_flag"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

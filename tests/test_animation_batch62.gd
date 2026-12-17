extends SceneTree
## Batch 62: dagger fast, one-hand anim, fists both.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch62.gd

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var dagger := FileAccess.get_file_as_string(
		"res://data/weapons/dagger.tres")
	check("dagger fast cooldown 0.10", dagger.contains("cooldown = 0.10"))
	var limb := FileAccess.get_file_as_string(
		"res://addons/anim/limb_anim.gd")
	var stab := limb.get_slice("\"stab\":", 1).get_slice("\"chop\":", 0)
	check("stab one hand ArmR only", stab.contains("ArmR")
		and not stab.contains("ArmL"))
	var punch := limb.get_slice("\"punch\":", 1).get_slice("\"stab\":", 0)
	check("fists punch alternating both arms",
		punch.contains("\"ArmL\" if _left else \"ArmR\""))
	var chop := limb.get_slice("\"chop\":", 1).get_slice("\"bow\":", 0)
	check("chop one hand ArmR only", chop.contains("ArmR")
		and not chop.contains("ArmL"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

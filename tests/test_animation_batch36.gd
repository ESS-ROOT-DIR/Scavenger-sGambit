extends SceneTree
## Batch 36 pins: grapple pull pose exact, dash unchanged control.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch36.gd

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var limb := FileAccess.get_file_as_string(
		"res://addons/anim/limb_anim.gd")
	var player := FileAccess.get_file_as_string("res://game/player.gd")
	var grapple_at := limb.find("if grappling:")
	var dash_at := limb.find("elif dashing:")
	check("grapple branch before dashing", grapple_at > 0
		and dash_at > grapple_at)
	check("grapple arms up reaching", limb.contains(
		"\"ArmL\": 2.9, \"ArmR\": 2.9"))
	check("grapple body lean head", limb.contains("\"Head\": 0.35"))
	check("dash pose unchanged control", limb.contains(
		"\"ArmL\": -1.1, \"ArmR\": -1.1"))
	check("grappling flag set on pull", player.contains("grappling = true"))
	check("grappling flag cleared landing", player.contains(
		"grappling = false"))
	check("pose fed grappling flag", limb.contains(
		"body.get(\"grappling\") == true"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

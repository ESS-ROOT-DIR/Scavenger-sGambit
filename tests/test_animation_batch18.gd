extends SceneTree
## Batch 18 pins: farm tool poses, hoe-bug regression.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch18.gd

const ToolPoses := preload("res://addons/anim/tool_poses.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	for tool in ["hoe", "watering_can", "fishing_rod", "seed_scatter"]:
		check("%s pose valid" % tool, ToolPoses.valid(tool),
			ToolPoses.pose(tool))
	# Positive control: current hoe pose passes.
	check("hoe pose actually passes", ToolPoses.valid_values(
		0.35, 1.05, 0.75, 0.45, 0.22))
	# Negative control: the old hoe bug fails every rule it broke.
	check("old -1.15 fold actually fails", not ToolPoses.valid_values(
		-1.15, 1.05, 0.75, 0.45, 0.22),
		ToolPoses.head_angle_deg(-1.15))
	check("old arms-behind-back actually fails", not ToolPoses.valid_values(
		0.35, -0.9, -0.9, 0.45, 0.22))
	check("overhead arc actually fails", not ToolPoses.valid_values(
		0.35, 1.05, 0.75, 0.9, 0.5))
	check("head angle math", absf(ToolPoses.head_angle_deg(0.35) - 70.0) < 1.0,
		ToolPoses.head_angle_deg(0.35))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

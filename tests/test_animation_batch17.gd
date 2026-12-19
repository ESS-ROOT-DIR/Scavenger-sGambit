extends SceneTree
## Batch 17 pins: farm hoe orientation + arm direction.
## Behavior, not source text (SG8-22 conversion 2026-12-19):
## build the real hoe and read the real tend-cycle grips.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch17.gd

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var farm = load("res://game/farm.gd").new()
	farm._build_hoe()
	var blade: Node3D = farm.hoe.get_child(1)
	check("blade not folded acute",
		absf(blade.rotation.x - 0.35) < 0.001, blade.rotation)
	check("blade hangs toward user",
		blade.position == Vector3(0, -1.45, 0.14), blade.position)
	# Arms ride the tend cycle now (hoe_tend_anim): grips
	# forward and staggered at the bite, left hand high.
	var HoeTendAnim = load(
		"res://addons/hoe_tend_anim/hoe_tend_anim.gd")
	var bite: Dictionary = HoeTendAnim.pose_at(
		HoeTendAnim.PERIOD * HoeTendAnim.BITE_PHASE)
	check("arms not behind back",
		float(bite["arm_l"]) > 0.0
		and float(bite["arm_r"]) > 0.0, bite)
	check("arms reach forward staggered",
		float(bite["arm_r"]) > float(bite["arm_l"]) + 0.2
		and float(bite["elbow_r"]) < float(bite["elbow_l"]),
		bite)
	# Blade plane vs handle: blade tilt 0.35 from handle axis means
	# the blade face sits ~70 degrees off the handle, not acute.
	var angle_deg := rad_to_deg(PI * 0.5 - blade.rotation.x)
	check("blade-handle angle not acute", angle_deg > 55.0, angle_deg)
	check("grip angles forward",
		float(bite["arm_r"]) > float(bite["arm_l"])
		and float(bite["arm_r"]) > 0.0)
	farm.free()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

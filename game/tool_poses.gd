extends RefCounted
## Farm tool poses as data, extracted after Micheal's hoe report:
## blade folded acute (-1.15 rad) and arms behind his back (-0.9).
## Rules every pose must pass, pinned in test_animation_batch18:
## tool head angle off handle never acute-folded, grips always
## forward of torso (arm X positive), swing arc never overhead.
## Audit 2026-12-16: farm.gd has ONLY the hoe pose. Watering can,
## fishing rod, and seed scatter have no tool visual or arm pose
## yet; their targets below are ready for whoever builds them.
## Farm call sites when wiring:
##   var pose := ToolPoses.pose("hoe")
##   blade.rotation.x = pose["head_tilt"]
##   arm.rotation.x = pose["grip_l"] + swing * pose["grip_swing"]
##   hoe.rotation.x = pose["arc_base"] + swing * pose["arc_amp"]

const POSES := {
	"hoe": {"head_tilt": 0.35, "head_offset_z": 0.14,
		"grip_l": 1.05, "grip_r": 0.75, "grip_swing": 0.30,
		"arc_base": 0.45, "arc_amp": 0.22},
	"watering_can": {"head_tilt": 0.55, "head_offset_z": -0.20,
		"grip_l": 0.85, "grip_r": 0.65, "grip_swing": 0.18,
		"arc_base": 0.55, "arc_amp": 0.15},
	"fishing_rod": {"head_tilt": 0.15, "head_offset_z": -0.10,
		"grip_l": 0.95, "grip_r": 0.70, "grip_swing": 0.45,
		"arc_base": -0.35, "arc_amp": 0.55},
	"seed_scatter": {"head_tilt": 0.0, "head_offset_z": 0.0,
		"grip_l": 0.55, "grip_r": 0.95, "grip_swing": 0.50,
		"arc_base": 0.30, "arc_amp": 0.35},
}

static func pose(tool: String) -> Dictionary:
	return POSES.get(tool, {})

## Angle between tool head plane and handle, degrees. The hoe bug
## was 90 - 66 = 24 degrees, folded acute. Healthy is 55..90.
static func head_angle_deg(head_tilt: float) -> float:
	return rad_to_deg(PI * 0.5 - absf(head_tilt))

static func valid(tool: String) -> bool:
	var p: Dictionary = POSES.get(tool, {})
	if p.is_empty():
		return false
	if head_angle_deg(float(p["head_tilt"])) < 55.0:
		return false
	if float(p["grip_l"]) <= 0.0 or float(p["grip_r"]) <= 0.0:
		return false
	# Arc peak: tool pitch never overhead (past ~1.2 rad the head
	# lifts above the hands and reads upside down).
	if absf(float(p["arc_base"])) + absf(float(p["arc_amp"])) > 1.2:
		return false
	return true

## Validate arbitrary values, for pins against the old hoe bug.
static func valid_values(head_tilt: float, grip_l: float,
		grip_r: float, arc_base: float, arc_amp: float) -> bool:
	return head_angle_deg(head_tilt) >= 55.0 and grip_l > 0.0 \
		and grip_r > 0.0 and absf(arc_base) + absf(arc_amp) <= 1.2

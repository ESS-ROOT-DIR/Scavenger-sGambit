extends RefCounted
## Climb rules (Micheal, 2026-12-16): no class climbs except
## Climber, unless the class is very specific. Phantom gets the
## cool exception: veil-cling, half Zephyr wall-climb
## speed (1.8 vs 3.6, Micheal 2026-12-21), mid slope.
## Everyone else walks slopes/ramps/stairs only. Floor
## angle 75 default (Micheal 2026-12-19: all slopes
## traversable; Act 2 terrain reaches 69.9 degrees and
## edges blocked normal walking at 65. Extreme slopes
## crawl at the slope-speed floor, walls stay walls).

const RULES := {
	"climber": {"can_climb": true, "climb_speed": 3.6,
		"floor_angle_deg": 78.0, "style": "full climb"},
	"phantom": {"can_climb": true, "climb_speed": 1.8,
		"floor_angle_deg": 76.0, "style": "veil-cling"},
}
const DEFAULT := {"can_climb": false, "climb_speed": 0.0,
	"floor_angle_deg": 75.0, "style": "no climb"}

static func rule_for(class_id: String) -> Dictionary:
	return RULES.get(class_id, DEFAULT).duplicate()

static func can_climb(class_id: String) -> bool:
	return bool(rule_for(class_id)["can_climb"])

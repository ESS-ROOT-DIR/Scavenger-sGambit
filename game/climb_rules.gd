extends RefCounted
## Climb rules (Micheal, 2026-12-16): no class climbs except
## Climber, unless the class is very specific. Phantom gets the
## cool exception: veil-cling, slower wall climb, mid slope.
## Everyone else walks slopes/ramps/stairs only. Floor angle
## 65 default (Micheal leeway: traverse higher than grass,
## extreme slopes crawl, walls stay walls).

const RULES := {
	"climber": {"can_climb": true, "climb_speed": 3.6,
		"floor_angle_deg": 72.0, "style": "full climb"},
	"phantom": {"can_climb": true, "climb_speed": 2.4,
		"floor_angle_deg": 68.0, "style": "veil-cling"},
}
const DEFAULT := {"can_climb": false, "climb_speed": 0.0,
	"floor_angle_deg": 65.0, "style": "no climb"}

static func rule_for(class_id: String) -> Dictionary:
	return RULES.get(class_id, DEFAULT).duplicate()

static func can_climb(class_id: String) -> bool:
	return bool(rule_for(class_id)["can_climb"])

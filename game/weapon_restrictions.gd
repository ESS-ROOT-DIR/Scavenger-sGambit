extends RefCounted
## Class weapon restrictions, single source. Tools (fists, axe,
## pickaxe) for everyone, farming is universal. Tank builds no
## dagger/bow. Monk fists only. Epic weapons class-locked.

const TOOLS := ["fists", "axe", "pickaxe"]

const ALLOWED := {
	"shield": ["wooden_sword", "sword", "greatsword"],
	"archer": ["wooden_sword", "sword", "dagger", "bow",
		"repeater_crossbow"],
	"climber": ["wooden_sword", "sword", "dagger", "chakram"],
	"bomber": ["wooden_sword", "sword", "turret"],
	"mage": ["wooden_sword", "dagger", "arc_staff"],
	"healer": ["wooden_sword", "sword", "bow"],
	"phantom": ["dagger", "chakram", "bow"],
	"monk": [],
	"starfall": ["dagger", "arc_staff", "chakram"],
}

static func can_use(class_id: String, weapon_id: String) -> bool:
	if weapon_id in TOOLS:
		return true
	return weapon_id in ALLOWED.get(class_id, [])

static func reason(class_id: String, weapon_id: String) -> String:
	if can_use(class_id, weapon_id):
		return ""
	return "%s cannot build %s." % [class_id.capitalize(),
		weapon_id.replace("_", " ")]

static func table() -> Array:
	var out: Array = []
	for class_id in ALLOWED:
		out.append({"class": class_id,
			"weapons": TOOLS + ALLOWED[class_id]})
	return out

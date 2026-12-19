extends RefCounted
## Class weapon restrictions, single source. Tools (fists, axe,
## pickaxe) for everyone, farming is universal. Tank builds no
## dagger/bow. Monk fists only. Epic weapons class-locked.

const TOOLS := ["fists", "axe", "pickaxe"]

const ALLOWED := {
	"shield": ["wooden_sword", "sword", "greatsword"],
	"archer": ["stone_dagger", "bow", "ironwood_bow", "repeater_crossbow"],
	"climber": ["stone_dagger", "iron_dagger", "mithril_double_daggers"],
	"bomber": ["firecracker", "bomb", "cluster_bomb", "turret"],
	"mage": ["wooden_staff", "arc_staff", "heartwood_staff"],
	"healer": ["acolyte_staff", "ironwood_staff", "heartwood_staff"],
	"phantom": ["stone_dagger", "iron_dagger", "mithril_double_daggers"],
	"monk": ["leather_gloves", "iron_knuckles", "mithril_knuckles"],
	"starfall": ["stone_chakram", "iron_chakram", "mithril_chakram"],
}

static func can_use(class_id: String, weapon_id: String) -> bool:
	if weapon_id in TOOLS:
		return true
	return weapon_id in ALLOWED.get(class_id, [])

## Rival Brain recipe list for one archetype: weapon
## recipes only where can_use allows them, non-weapon
## crafts (bandage, cooked meat, rope) for everyone.
## Without this the Brain walks every recipe after its
## priority list, so Iris Atlas with wood and rope in
## the bag crafted a bow and shot Vex (2026-12-19).
static func rival_recipes(class_id: String,
		recipes: Array) -> Array:
	var out: Array = []
	for recipe in recipes:
		if recipe == null:
			continue
		if recipe.get("output_weapon") != null \
				and not can_use(class_id, str(recipe.id)):
			continue
		out.append(recipe)
	return out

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

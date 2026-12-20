extends RefCounted
## Three-tier main weapon line per class. Upgrade consumes previous.
const LINES := {
	"shield": ["wooden_sword", "sword", "greatsword"],
	"archer": ["bow", "ironwood_bow", "repeater_crossbow"],
	"climber": ["stone_dagger", "iron_dagger", "mithril_double_daggers"],
	"bomber": ["firecracker", "bomb", "cluster_bomb"],
	"mage": ["wooden_staff", "arc_staff", "heartwood_staff"],
	"healer": ["acolyte_staff", "ironwood_staff", "heartwood_staff"],
	"phantom": ["stone_dagger", "iron_dagger", "mithril_double_daggers"],
	"monk": ["leather_gloves", "iron_knuckles", "mithril_knuckles"],
	"starfall": ["stone_chakram", "iron_chakram", "mithril_chakram"],
}
## Starting weapon replaces fists, inherent at match start:
## Artemis stone dagger (first line craft consumes it, hunting
## bow); Hyperion iron chakram, mid-chain, upgraded from there
## to mithril (stone tier is below his start, never crafted).
const STARTING := {"archer": "stone_dagger", "starfall": "iron_chakram"}
const ARMOR_LINES := {
	"mage": ["cloth_armor", "leather_armor"], "healer": ["cloth_armor", "leather_armor"],
	"starfall": ["leather_armor", "iron_armor"], "phantom": ["cloth_armor", "leather_armor"],
	"climber": ["cloth_armor", "leather_armor"], "monk": ["cloth_armor", "leather_armor"],
	"archer": ["leather_armor", "iron_armor"], "bomber": ["iron_armor", "mithril_armor"],
	"shield": ["iron_armor", "mithril_armor"],
}
const ARMOR := ["cloth_armor", "leather_armor", "iron_armor", "mithril_armor"]
## Base flat armor per class (Micheal 2026-12-19: Atlas 5,
## Hyperion 3, Wukong 4, Vulcan 2, others verified at their
## first armor tier value: Artemis leather 2, cloth classes
## Zephyr/Merlin/Vesta/Lilith 1). One table, player and
## rival parity; worn armor replaces it only when higher.
const BASE_ARMOR := {"shield": 5.0, "archer": 2.0,
	"climber": 1.0, "bomber": 2.0, "mage": 1.0,
	"healer": 1.0, "phantom": 1.0, "monk": 4.0,
	"starfall": 3.0}
static func base_armor(class_id: String) -> float:
	return float(BASE_ARMOR.get(class_id, 1.0))
## Monk fist-line damage bonus (SG1-128): bare fists
## carried +2.0 scale (3 dmg x3 = 9/swing) while crafted
## gloves/knuckles got none, so crafting was a forced
## downgrade until mithril. Bonus tapers as weapon
## damage rises; per-swing stays monotonic 9<10<12<15.
## Tier values shaping for Micheal's hands.
const MONK_FIST_BONUS := {"Fists": 2.0, "Leather Gloves": 1.0,
	"Iron Knuckles": 0.5, "Mithril Knuckles": 0.25}
static func monk_fist_bonus(title: String) -> float:
	return float(MONK_FIST_BONUS.get(title, 0.0))
const ARMOR_REDUCTION := [0.0, 0.05, 0.10, 0.20, 0.35]
const ARMOR_RECIPES := {"cloth_armor": {"herb": 6}, "leather_armor": {"hide": 3}, "iron_armor": {"iron_ore": 3, "hide": 1}, "mithril_armor": {"mithril": 4, "iron_ore": 2, "hide": 2}}
static func hide_chance(kind: String) -> float:
	if kind in ["rat", "rabbit"]: return 0.40
	if kind == "bat": return 0.10
	if kind == "beast": return 1.0
	return 0.0
static func reduced(damage: float, armor_tier: int) -> float:
	return maxf(0.0, damage) * (1.0 - ARMOR_REDUCTION[clampi(armor_tier, 0, 4)])

const HITS := {"mithril_double_daggers": 2}
## Worn flat armor (Micheal 2026-12-19): cloth 2,
## leather 4, iron 6, mithril 8.
const ARMOR_VALUES := [0.0, 2.0, 4.0, 6.0, 8.0]

const BLAST_RESIST := {"cloth_armor": 0.02, "leather_armor": 0.10, "iron_armor": 0.25, "mithril_armor": 0.50}
static func blast_reduced(damage: float, armor_id: String) -> float:
	return maxf(0.0, damage) * (1.0 - float(BLAST_RESIST.get(armor_id, 0.0)))
static func blast_taken_frac(class_id: String, armor_id: String) -> float:
	var frac := 1.0 - float(BLAST_RESIST.get(armor_id, 0.0))
	frac *= 1.0 - float(ARMOR_REDUCTION[ARMOR.find(armor_id) + 1]) if armor_id in ARMOR else 1.0
	if class_id == "shield":
		frac *= 0.30
	return frac

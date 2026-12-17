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
const ARMOR := ["leather_armor", "iron_armor", "mithril_armor"]
const ARMOR_REDUCTION := [0.0, 0.10, 0.20, 0.35]
const ARMOR_RECIPES := [{"hide": 3}, {"iron_ore": 3, "hide": 1}, {"mithril": 1, "iron_ore": 2}]
static func hide_chance(kind: String) -> float:
	if kind in ["rat", "rabbit"]: return 0.05
	if kind == "beast": return 0.40
	return 0.0
static func reduced(damage: float, armor_tier: int) -> float:
	return damage * (1.0 - ARMOR_REDUCTION[clampi(armor_tier, 0, 3)])

const HITS := {"mithril_double_daggers": 2}
const ARMOR_VALUES := [0.0, 2.0, 4.0, 7.0]

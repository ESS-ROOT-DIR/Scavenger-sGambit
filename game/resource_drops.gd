extends RefCounted
## Secondary resource drops draft (Micheal 2026-12-16).
## Gold coin is NOT dead: gold node pays 100 banked instantly,
## plus rare finds. Heart of the Mountain is rarest core.
## Armory unlock gates mithril/iron/ironwood/heartwood crafting.
const DROPS := {
	"gold": [
		{"id": "heart_of_mountain", "chance": 0.0005, "title": "Heart of the Mountain"},
		{"id": "cartridge", "chance": 0.002, "title": "Cartridge"},
		{"id": "gemstone", "chance": 0.50, "title": "Gemstone"},
	],
	"mithril": [
		{"id": "epic_weapon_core", "chance": 0.01, "armory": true},
		{"id": "armor_plate", "chance": 0.03, "armory": true},
	],
	"iron": [
		{"id": "nails", "chance": 0.08, "armory": true},
		{"id": "trap_parts", "chance": 0.05, "armory": true},
		{"id": "bandage_clips", "chance": 0.04, "armory": true},
	],
	"ironwood": [
		{"id": "ironwood_seed", "chance": 0.03},
		{"id": "mushroom", "chance": 0.04},
		{"id": "spice", "chance": 0.03},
		{"id": "tool_handle", "chance": 0.02, "armory": true},
		{"id": "rod_blank", "chance": 0.01, "armory": true},
		{"id": "shield_rim", "chance": 0.01, "armory": true},
	],
	"heartwood": [
		{"id": "heartwood_pole", "chance": 0.005},
		{"id": "heartwood_seed", "chance": 0.02},
		{"id": "spice", "chance": 0.05},
	],
	"tree": [{"id": "spice", "chance": 0.02}, {"id": "worm", "chance": 0.03}],
	"rock": [{"id": "salt", "chance": 0.05}, {"id": "grub", "chance": 0.02}],
}
const GEM_PURPOSE := "Cosmetics, convenience, cartridge unlocks, farm decor. Never power, never shards."
static func roll(kind: String, rng: RandomNumberGenerator, armory_unlocked: bool = false) -> String:
	for drop in DROPS.get(kind, []):
		if bool(drop.get("armory", false)) and not armory_unlocked:
			continue
		if rng.randf() < float(drop["chance"]):
			return str(drop["id"])
	return ""
static func cartridge_pick(unowned: Array, rng: RandomNumberGenerator) -> String:
	if unowned.is_empty():
		return ""
	return str(unowned[rng.randi_range(0, unowned.size() - 1)])

## Premium gold: always fair range, instantly cached, never lost
## like gems/shards. Mithril sometimes smaller, heartwood same
## chance even smaller.
static func gold_payout(kind: String, rng: RandomNumberGenerator) -> int:
	match kind:
		"gold":
			return rng.randi_range(80, 120)
		"mithril":
			return rng.randi_range(10, 30) if rng.randf() < 0.20 else 0
		"heartwood":
			return rng.randi_range(5, 15) if rng.randf() < 0.20 else 0
	return 0

static func nemesis_heart_chance(difficulty: int) -> float:
	# Normal base double, doubles per difficulty, Nightmare max
	return 0.001 * pow(2.0, clampi(difficulty, 0, 3))

static func gemstone_count(kind: String, rng: RandomNumberGenerator) -> int:
	if kind == "gold": return rng.randi_range(3, 5)
	if kind == "mithril" and rng.randf() < 0.10: return rng.randi_range(1, 3)
	return 0

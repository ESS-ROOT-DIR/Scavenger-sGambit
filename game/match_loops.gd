extends RefCounted
## Farm <-> match loops (Micheal 2026-12-16): last hit of a
## match node occasionally pays farm stock. Ore and grasses
## turn up worms for the pond, trees glow grubs, rock mineral
## fertilizer for plots. Herb seeds live in act_seeds.gd.
## Pure roll table; main applies outcomes to meta.
## Rates raised 2026-12-18: 5% ore / 1% tree meant a whole
## match expected zero bait (Micheal got none).
## Vegetation extras halved 2026-12-20 07:44 (herb worm
## 15% -> 7.5%, tree grub 10% -> 5%); ore/rock untouched.

## kind -> [chance, drop_id, label]. Drop ids are meta stock:
## bait_stock worm/glow_grub, fertilizer bags.
const LAST_HIT := {
	"iron": [0.20, "worm", "worm bait"],
	"gold": [0.20, "worm", "worm bait"],
	"herb": [0.075, "worm", "worm bait"],
	"tree": [0.05, "glow_grub", "glow grub bait"],
	"rock": [0.10, "fertilizer", "fertilizer bag"],
}

## Damage banked per yield unit. Vegetation (tree, herb)
## halved 2026-12-20 07:44: 24 damage per yield instead of
## 12, so a node pays half the drop quantity, seed rolls
## and XP included, same swings to deplete.
const VEGETATION_KINDS := ["tree", "herb"]
static func yield_damage(kind: String) -> float:
	return 24.0 if kind in VEGETATION_KINDS else 12.0

static func chance_for(kind: String) -> float:
	return float(LAST_HIT[kind][0]) if LAST_HIT.has(kind) else 0.0

## Roll in [0,1). Empty dict means no drop this node.
static func last_hit_drop(kind: String, roll: float) -> Dictionary:
	if not LAST_HIT.has(kind) or roll >= chance_for(kind):
		return {}
	var row: Array = LAST_HIT[kind]
	return {"id": str(row[1]), "label": str(row[2]),
		"chance": float(row[0])}

## Ironwood (tier-2) share by act (Micheal 2026-12-20):
## none Act 1, introduced Act 2 at the old 2% intro
## rate, scaled 2/4/6 across Acts 2/3/4, total spawn
## rates reduced. Scatter guarantees at least one
## ironwood tree from Act 2, rare never absent after
## the gate. Tier-3 floor zero before Act 3.
const IRONWOOD_SHARE := [0.0, 0.02, 0.04, 0.06]
const TIER3_FLOOR := [0, 0, 2, 3]
static func tier3_floor(act: int) -> int:
	return TIER3_FLOOR[clampi(act, 0, 3)]
static func ironwood_share(act: int) -> float:
	return IRONWOOD_SHARE[clampi(act, 0, 3)]

## Resource families, three tiers each (Micheal ruling):
## wood/ironwood/heartwood, stone/iron/mithril, herb
## scales yield. Gold is its own low band, shop gold.
static func tier_item(kind: String, tier: int) -> String:
	match kind:
		"tree":
			return ["wood", "ironwood", "heartwood"][clampi(tier, 1, 3) - 1]
		"rock":
			return "mithril" if tier >= 3 else "stone"
		"iron":
			return "mithril" if tier >= 3 else "iron_ore"
		"gold":
			return "gold_ore"
		"herb":
			return "herb"
	return kind
## Exact spawn rate table (Micheal 2026-12-20): total
## rates reduced, old 2% intro moved to Act 2.
## Act 1 no iron, no ironwood. Act 2 iron and
## ironwood introduced at 2%. Act 3 tier-2 4%,
## mithril/Heartwood arrive at 2%. Act 4 tier-2 6%,
## tier-3 6%. Gold doubles every act.
# Gold spawns half (Micheal 2026-12-18): every act band halved
# from 0.4/2/4/8%. The old guaranteed floor node is halved too:
# a seeded 50% floor roll, so rare can now mean absent.
# Halved again across the board (Micheal 2026-12-20 07:43):
# bands 0/1/2/4% -> 0/0.5/1/2%, floor roll 50% -> 25%.
## Act gating (Micheal 2026-12-19) supersedes the old
## Act 1 trickle: Act 1 no iron, no ironwood, no gold.
# Gold rare (Micheal 2026-12-20 08:59): order of
# magnitude down in total availability, Act 2 about
# 0.5%, no minimum or floor, cap two per map, no
# difficulty inflation, one-and-done no respawn.
const GOLD_CHANCE := [0.0, 0.005, 0.0075, 0.01]
const GOLD_FLOOR_CHANCE := 0.0
const GOLD_CAP := 2
const CHEST_CHANCE := [0.0, 0.005, 0.01, 0.02]
const IRON_CHANCE := [0.0, 0.02, 0.04, 0.06]
## Iron floor (round seventy-eight dice audit):
## mithril and ironwood had guarantees, iron had
## none, and centre-weighted rejection bias left
## Act 2/3 maps with zero iron in the sample.
## At least two iron nodes Acts 2-4, shaping.
const IRON_FLOOR := [0, 2, 2, 2]
const ROCK_CHANCE := [0.19, 0.19, 0.22, 0.25]
const HERB_CHANCE := [0.144, 0.144, 0.16, 0.18]
const TIER2_CHANCE := [0.0, 0.02, 0.04, 0.06]
const TIER3_CHANCE := [0.0, 0.0, 0.02, 0.06]
static func gold_chance(act: int, difficulty: int = 0) -> float:
	if act <= 0:
		return 0.0 # Act 1 no gold, difficulty cannot bend it
	return GOLD_CHANCE[clampi(act, 0, 3)]
## Chests keep their own band (round 42 halved), not
## dragged down by the gold rarity cut.
static func chest_chance(act: int, difficulty: int = 0) -> float:
	if act <= 0:
		return 0.0
	return CHEST_CHANCE[clampi(act, 0, 3)] * (1.0 + 0.5 * clampi(difficulty, 0, 3))
static func iron_chance(act: int) -> float:
	return IRON_CHANCE[clampi(act, 0, 3)]
static func iron_floor(act: int) -> int:
	return IRON_FLOOR[clampi(act, 0, 3)]
static func rock_chance(act: int) -> float:
	return ROCK_CHANCE[clampi(act, 0, 3)]
static func herb_chance(act: int) -> float:
	return HERB_CHANCE[clampi(act, 0, 3)]
static func tier2_chance(act: int) -> float:
	return TIER2_CHANCE[clampi(act, 0, 3)]
static func tier3_chance(act: int) -> float:
	return TIER3_CHANCE[clampi(act, 0, 3)]
static func tier_chance(act: int) -> float:
	return tier2_chance(act) + tier3_chance(act)
static func roll_tier(act: int, roll: float) -> int:
	if roll < tier3_chance(act):
		return 3
	if roll < tier_chance(act):
		return 2
	return 1

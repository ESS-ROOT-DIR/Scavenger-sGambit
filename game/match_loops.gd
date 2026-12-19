extends RefCounted
## Farm <-> match loops (Micheal 2026-12-16): last hit of a
## match node occasionally pays farm stock. Ore and grasses
## turn up worms for the pond, trees glow grubs, rock mineral
## fertilizer for plots. Herb seeds live in act_seeds.gd.
## Pure roll table; main applies outcomes to meta.
## Rates raised 2026-12-18: 5% ore / 1% tree meant a whole
## match expected zero bait (Micheal got none).

## kind -> [chance, drop_id, label]. Drop ids are meta stock:
## bait_stock worm/glow_grub, fertilizer bags.
const LAST_HIT := {
	"iron": [0.20, "worm", "worm bait"],
	"gold": [0.20, "worm", "worm bait"],
	"herb": [0.15, "worm", "worm bait"],
	"tree": [0.10, "glow_grub", "glow grub bait"],
	"rock": [0.10, "fertilizer", "fertilizer bag"],
}

static func chance_for(kind: String) -> float:
	return float(LAST_HIT[kind][0]) if LAST_HIT.has(kind) else 0.0

## Roll in [0,1). Empty dict means no drop this node.
static func last_hit_drop(kind: String, roll: float) -> Dictionary:
	if not LAST_HIT.has(kind) or roll >= chance_for(kind):
		return {}
	var row: Array = LAST_HIT[kind]
	return {"id": str(row[1]), "label": str(row[2]),
		"chance": float(row[0])}

## Top-tier (tier-3) share of tier rolls by act. Ironwood
## is tier-2 and IS supposed to be Act1 rare (Micheal
## correction 2026-12-16, not never Act1): tier chance
## Act1 is 2% and scatter guarantees at least one
## ironwood tree per map, so rare never means absent.
const IRONWOOD_SHARE := [0.0, 0.02, 0.06, 0.12]
const TIER3_FLOOR := [0, 1, 3, 6]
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
## Exact spawn rate table (Micheal resource pass).
## Act1 iron/ironwood low 2%, no mithril/heartwood.
## Act2 mithril/heartwood introduced low 2%, tier2 up.
## Act3/4 every rate up. Gold doubles every act.
# Gold spawns half (Micheal 2026-12-18): every act band halved
# from 0.4/2/4/8%. The old guaranteed floor node is halved too:
# a seeded 50% floor roll, so rare can now mean absent.
## Act gating (Micheal 2026-12-19) supersedes the old
## Act 1 trickle: Act 1 no iron, no ironwood, no gold.
const GOLD_CHANCE := [0.0, 0.01, 0.02, 0.04]
const GOLD_FLOOR_CHANCE := 0.5
const IRON_CHANCE := [0.0, 0.10, 0.16, 0.22]
const ROCK_CHANCE := [0.19, 0.19, 0.22, 0.25]
const HERB_CHANCE := [0.144, 0.144, 0.16, 0.18]
const TIER2_CHANCE := [0.0, 0.10, 0.20, 0.30]
const TIER3_CHANCE := [0.0, 0.02, 0.06, 0.12]
static func gold_chance(act: int, difficulty: int = 0) -> float:
	if act <= 0:
		return 0.0 # Act 1 no gold, difficulty cannot bend it
	return GOLD_CHANCE[clampi(act, 0, 3)] * (1.0 + 0.5 * clampi(difficulty, 0, 3))
static func iron_chance(act: int) -> float:
	return IRON_CHANCE[clampi(act, 0, 3)]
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

extends RefCounted
## Run economy policy, ported from Hero3D economy (2026-12-15).
## Pure caller-applies module: the match asks, this answers, the
## wallet/meta layer pays. Three currencies, never mixed:
##   Gold   soft, home currency. Materials never auto-sell
##          (Micheal 2026-12-22): act wins bank them home,
##          the farm shop sells them by hand, exact total.
##   Gems   premium, purple diamond. Bought in the title store
##          (cosmetics/convenience only, STORE_CHARTER) or found
##          in tiny chances below. Never buys power or shards.
##   Shards Soul Shards, earned meta progression. Never sold,
##          never granted by packs or ads (charter rule 3).
##
## Death brings no materials home (locked farm direction), so
## conversion pays on a won/home run only. Bag capacity is the
## natural anti-farm cap; no diminishing returns needed.
##
## Premium chances are a trickle against the 300-gem base pack:
## tier 1/2 harvests never drop gems, tier 3+ can, enemies carry
## a tiny chance. A good run finds about a gem, not a pack.

## Sell value by tier: manual shop selling of banked
## materials, and duplicate heirloom weapon melt.
const GOLD_BY_TIER := {1: 1, 2: 2, 3: 4, 4: 10, 5: 25}

## Gold ore pays instantly on yield, with the XP (Micheal
## 2026-12-16): premium roll 80-120 per yield (SG1-95),
## averaging this 100 straight to the bank, no bag item
## to sell later, no double dip at act end.
const GOLD_ORE_INSTANT_COINS := 100

## Premium gem drop chance per harvest, by node/item tier.
const GEM_CHANCE_BY_TIER := {1: 0.0, 2: 0.0, 3: 0.05, 4: 0.08, 5: 0.12}

const GEM_CHANCE_ENEMY := 0.03
const GEM_CHANCE_ELITE := 0.10

static func gold_value(tier: int) -> int:
	return int(GOLD_BY_TIER.get(clampi(tier, 1, 5), 1))

const SeasonalAnimals := preload(
	"res://game/seasonal_animals.gd")

## One sell table for every material exit: act-win
## barehanded sell and victory/extract gold home read
## the same tiers. Round seventeen: the end-run copy
## lacked gold_ore, reagents, and crafted uses, so
## those converted to zero gold with no toast.
## Reagents tier 2, crafted uses tier 3: nothing
## seasonal silently rides in the bag.
static func material_tiers() -> Dictionary:
	var tiers := {"wood": 1, "stone": 1, "herb": 1,
		"cloth": 1, "iron_ore": 2, "ironwood": 2,
		"hide": 2, "meat": 2, "rope": 2,
		"bandage": 2, "cooked_meat": 3, "gold_ore": 5,
		"mithril": 3, "heartwood": 3}
	for id in SeasonalAnimals.REAGENT_ITEMS:
		tiers[id] = 2
	for id in SeasonalAnimals.CRAFTED_ITEMS:
		tiers[id] = 3
	return tiers

## No auto-selling, ever (Micheal 2026-12-22
## 18:06 EST). Act-win and home runs bank
## materials into meta.material_bank; selling is
## manual at the farm shop. The seam stays so
## every exit reads the same law: zero gold here.
static func convert_home(_items: Array,
		_won: bool) -> int:
	return 0

const MATERIAL_NAMES := {
	"wood": "Wood", "stone": "Stone",
	"herb": "Herbs", "cloth": "Cloth",
	"iron_ore": "Iron Ore",
	"ironwood": "Ironwood", "hide": "Hide",
	"meat": "Meat", "rope": "Rope",
	"bandage": "Bandage",
	"cooked_meat": "Cooked Meat",
	"gold_ore": "Gold Ore",
	"mithril": "Mithril",
	"heartwood": "Heartwood"}

## Manual sell catalog for the farm shop: every
## known material, sell price by tier, banked
## count rides the shop inventory dictionary.
static func sell_catalog(bank: Dictionary) -> Array:
	var tiers := material_tiers()
	var out: Array = []
	var ids: Array = tiers.keys()
	ids.sort()
	for id in ids:
		if int(bank.get(id, 0)) <= 0:
			continue
		var tier := int(tiers[id])
		out.append({
			"id": id,
			"name": str(MATERIAL_NAMES.get(id,
				str(id).replace("_", " ").capitalize())),
			"category": "tier %d" % tier,
			"description": "Banked from your runs. Sell by hand, exact total.",
			"buy_price": gold_value(tier) * 2,
			"sell_price": gold_value(tier),
			"currency": "gold", "stock": -1})
	return out

static func gem_chance_harvest(tier: int) -> float:
	return float(GEM_CHANCE_BY_TIER.get(clampi(tier, 1, 5), 0.0))

static func gem_chance_enemy(elite: bool) -> float:
	return GEM_CHANCE_ELITE if elite else GEM_CHANCE_ENEMY

## Roll a premium drop. Seeded RNG in tests/replays.
static func roll_gem(chance: float, rng: RandomNumberGenerator = null) -> bool:
	if chance <= 0.0:
		return false
	var r := rng.randf() if rng != null else randf()
	return r < chance

## Heirloom tie-in: one weapon per family per run counts toward
## the heirloom (docs/HEIRLOOMS.md, unchanged). A duplicate family
## weapon brought home the same run melts to gold by tier instead
## of counting twice, so crafting extras still pays without
## letting one run forge an heirloom.
static func duplicate_weapon_gold(tier: int) -> int:
	return gold_value(tier) * 4

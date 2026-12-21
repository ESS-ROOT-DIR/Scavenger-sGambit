extends RefCounted
## Rod and bait tier tables as pure functions. No nodes, no clock,
## no meta: the caller owns ownership, stock, and saving, this file
## only answers what a rod or bait does to a cast.
##
## Bait tiers (Micheal round sixty-one): bread/crumb tier
## one, worm two, glow grub three, koi lure four (lure
## lives in fishing_bait.gd). Wait ladder climbs tiers:
## bread 1.0, worm 0.85, grub 0.82 wait with glow x2.

const Fishing := preload("res://game/fishing.gd")

## Fixed order. Iteration order is part of determinism: never sort it.
const ROD_ORDER := ["twig", "reed", "ironwood"]
const BAIT_ORDER := ["crumb", "worm", "glow_grub"]
const KOI_TIER_ORDER := ["cinder", "ember", "blaze", "phoenix"]

## koi_tier_cap indexes KOI_TIER_ORDER. Phoenix sits above every cap:
## it only rolls on an Ironwood rod with a perfect cast.
const RODS := {
	"twig": {"title": "Twig Rod", "cost_gold": 0, "cost_premium": 0,
		"requires_furnace": false, "hook_bonus_ms": 0,
		"perfect_bonus_ms": 0, "koi_tier_cap": 0},
	"reed": {"title": "Reed Rod", "cost_gold": 1000, "cost_premium": 25,
		"requires_furnace": false, "hook_bonus_ms": 60,
		"perfect_bonus_ms": 20, "koi_tier_cap": 1},
	"ironwood": {"title": "Ironwood Rod", "cost_gold": 3000, "cost_premium": 75,
		"requires_furnace": true, "hook_bonus_ms": 120,
		"perfect_bonus_ms": 40, "koi_tier_cap": 2},
}

## weight_mult applies per species through weight_mult(): crumb
## favours commons, glow grub favours the night and trophy fish.
## Sources: worm from plot harvests, crumb crafted from herbs,
## glow grub crafted from eels.
const BAITS := {
	"crumb": {"title": "Bread Bait", "tier": 1,
		"bite_wait_mult": 1.0,
		"common_mult": 1.5, "glow_mult": 1.0},
	"worm": {"title": "Worm", "tier": 2,
		"bite_wait_mult": 0.85,
		"common_mult": 1.1, "glow_mult": 1.1},
	"glow_grub": {"title": "Glow Grub", "tier": 3,
		"bite_wait_mult": 0.82,
		"common_mult": 1.0, "glow_mult": 2.0},
}
const GLOW_SPECIES := ["eel", "catfish", "ember_koi"]
const EELS_PER_GRUB_BATCH := 1
const GRUBS_PER_BATCH := 2

## Tier odds inside a koi catch, before rod cap renormalises them.
## Embers are fishing-only currency; a perfect cast doubles payout,
## which keeps base Twig/Cinder at the session's original 5 / 10.
const KOI_TIERS := {
	"cinder": {"title": "Cinder Koi", "weight": 55.0, "embers": 5},
	"ember": {"title": "Ember Koi", "weight": 30.0, "embers": 15},
	"blaze": {"title": "Blaze Koi", "weight": 12.0, "embers": 40},
	"phoenix": {"title": "Phoenix Koi", "weight": 3.0, "embers": 100},
}

static func rod_ok(rod_id: String) -> bool:
	return RODS.has(rod_id)

static func bait_ok(bait_id: String) -> bool:
	return BAITS.has(bait_id)

## Unknown gear falls back to base values, never to a bonus.
static func hook_window_ms(fish_id: String, rod_id: String) -> float:
	if not Fishing.FISH.has(fish_id):
		return 0.0
	var bonus := 0
	if RODS.has(rod_id):
		bonus = int(RODS[rod_id]["hook_bonus_ms"])
	return float(Fishing.FISH[fish_id]["hook_ms"]) + float(bonus)

static func hook_ok(fish_id: String, reaction_ms: float, rod_id: String) -> bool:
	if not Fishing.FISH.has(fish_id):
		return false
	return reaction_ms >= 0.0 and reaction_ms <= hook_window_ms(fish_id, rod_id)

## Better poles expand green Great and yellow Good
## zones (Micheal 06:30); gold Perfect line never
## changes. perfect_bonus_ms is the zone expansion.
const PERFECT_MS := Fishing.PERFECT_MS
static func great_ms(rod_id: String) -> float:
	var bonus := float(RODS[rod_id]["perfect_bonus_ms"]) \
		if RODS.has(rod_id) else 0.0
	return Fishing.GREAT_MS + bonus
static func good_ms(rod_id: String) -> float:
	var bonus := float(RODS[rod_id]["perfect_bonus_ms"]) \
		if RODS.has(rod_id) else 0.0
	return Fishing.GOOD_MS + bonus * 1.5
static func quality_from_error(error_ms: float, rod_id: String) -> String:
	var off := absf(error_ms) - 0.001 # float edge
	if off <= PERFECT_MS:
		return "perfect"
	if off <= great_ms(rod_id):
		return "great"
	if off <= good_ms(rod_id):
		return "good"
	return "miss"

static func bite_wait_mult(bait_id: String) -> float:
	if not BAITS.has(bait_id):
		return 1.0
	return float(BAITS[bait_id]["bite_wait_mult"])

static func weight_mult(fish_id: String, bait_id: String) -> float:
	if not BAITS.has(bait_id) or not Fishing.FISH.has(fish_id):
		return 1.0
	if fish_id in GLOW_SPECIES:
		return float(BAITS[bait_id]["glow_mult"])
	if int(Fishing.FISH[fish_id]["rarity"]) == 0:
		return float(BAITS[bait_id]["common_mult"])
	return 1.0

## Fishing.pick_fish plus bait weight and an optional pity
## multiplier on koi. One randf per roll, pond order fixed.
static func pick_fish(rng: RandomNumberGenerator, phase: String,
		quality: String, bait_id: String = "worm",
		pity_mult: float = 1.0, rare_mult: float = 1.0) -> String:
	var ids: Array = []
	var weights: Array = []
	var total := 0.0
	for id in Fishing.ORDER:
		var rarity := int(Fishing.FISH[id]["rarity"])
		if not Fishing.bite_ok(id, phase):
			continue
		if quality == "miss" and rarity > 0:
			continue
		var w := float(Fishing.FISH[id]["pond_weight"])
		w *= Fishing.quality_rare_mult(quality, rarity)
		w *= weight_mult(id, bait_id)
		if id == "ember_koi":
			w *= pity_mult
		if rarity >= 1:
			w *= rare_mult
		ids.append(id)
		weights.append(w)
		total += w
	if ids.is_empty():
		return ""
	var roll := rng.randf() * total
	for i in ids.size():
		roll -= float(weights[i])
		if roll < 0.0:
			return str(ids[i])
	return str(ids[ids.size() - 1])

## Tier roll inside a koi catch. Tiers above the rod cap are removed
## and the remaining weights renormalise. Phoenix additionally needs
## a perfect cast on Ironwood. Unknown rod means Twig: Cinder only.
static func roll_koi_tier(rng: RandomNumberGenerator, rod_id: String,
		perfect_cast: bool) -> String:
	var cap := 0
	if RODS.has(rod_id):
		cap = int(RODS[rod_id]["koi_tier_cap"])
	var ids: Array = []
	var total := 0.0
	for i in KOI_TIER_ORDER.size():
		var tier: String = KOI_TIER_ORDER[i]
		if tier == "phoenix":
			if rod_id != "ironwood" or not perfect_cast:
				continue
		elif i > cap:
			continue
		ids.append(tier)
		total += float(KOI_TIERS[tier]["weight"])
	var roll := rng.randf() * total
	for tier in ids:
		roll -= float(KOI_TIERS[tier]["weight"])
		if roll < 0.0:
			return tier
	return str(ids[ids.size() - 1])

static func embers_for_tier(tier_id: String, quality: String) -> int:
	if not KOI_TIERS.has(tier_id):
		return 0
	var embers := int(KOI_TIERS[tier_id]["embers"])
	return embers * 2 if quality == "perfect" else embers

## Purchase gate as a pure check. Caller owns gold and ownership
## Pricing law: rods gold + premium, never embers
## (Micheal 2026-12-21). Reed 1000 gold his number;
## premium 25/75 shaping, furnace gate kept.
## and applies the result; this never spends anything.
static func can_buy_rod(rod_id: String, gold: int, furnace_built: bool,
		owned: Array, premium: int = 999999999) -> Dictionary:
	if not RODS.has(rod_id):
		return {"ok": false, "reason": "unknown_rod", "cost_gold": 0, "cost_premium": 0}
	var cost := int(RODS[rod_id]["cost_gold"])
	var premium_cost := int(RODS[rod_id].get("cost_premium", 0))
	if rod_id in owned:
		return {"ok": false, "reason": "owned", "cost_gold": cost, "cost_premium": premium_cost}
	if bool(RODS[rod_id]["requires_furnace"]) and not furnace_built:
		return {"ok": false, "reason": "needs_furnace", "cost_gold": cost, "cost_premium": premium_cost}
	if gold < cost:
		return {"ok": false, "reason": "needs_gold", "cost_gold": cost, "cost_premium": premium_cost}
	if premium < premium_cost:
		return {"ok": false, "reason": "needs_premium", "cost_gold": cost, "cost_premium": premium_cost}
	return {"ok": true, "reason": "", "cost_gold": cost, "cost_premium": premium_cost}

## Returns {ok, eels_spent, bait_gained}. Caller applies to meta.
static func craft_glow_grub(eels_available: int) -> Dictionary:
	if eels_available < EELS_PER_GRUB_BATCH:
		return {"ok": false, "eels_spent": 0, "bait_gained": 0}
	return {"ok": true, "eels_spent": EELS_PER_GRUB_BATCH,
		"bait_gained": GRUBS_PER_BATCH}

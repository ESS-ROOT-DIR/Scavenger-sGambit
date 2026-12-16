extends RefCounted
## Epic rod + tier-4 fish design rows, pure data + verdicts.
## Single-sources the existing ladders: rod row shape matches
## fishing_gear RODS, tier row shape matches fish_tiers TIERS,
## species shape matches fishing FISH. Nothing here duplicates
## those tables; schema merges these rows in at wiring time.
##
## Micheal ruling 2026-12-16: best pole is an epic GIFT, not a
## purchase. No price anywhere. Tier-4 fish price stays the
## fish_tiers placeholder. Gift id matches gift_grants.gd.

const Gear := preload("res://game/fishing_gear.gd")
const Tiers := preload("res://game/fish_tiers.gd")
const Fishing := preload("res://game/fishing.gd")

## Next rung above Ironwood: hook +200, perfect +60, koi cap
## Phoenix (index 3), bite wait x0.30, reel speed 2.4.
const EPIC_ROD_ID := "epic"
const EPIC_GIFT_ID := "epic_fishing_rod"
const EPIC_ROD := {"title": "Epic Rod", "cost_shards": 0,
	"gift_only": true, "gift_id": EPIC_GIFT_ID,
	"requires_furnace": false, "hook_bonus_ms": 200,
	"perfect_bonus_ms": 60, "koi_tier_cap": 3,
	"bite_wait_mult": 0.30, "reel_speed": 2.4}

## Heartwood drop pole (Micheal 2026-12-16): heartwood drops
## it at super low chance, better than shop Ironwood, worse
## than friend gift epic. Chance PLACEHOLDER his call.
const HEARTWOOD_ROD_ID := "heartwood"
const HEARTWOOD_DROP_CHANCE := 0.005
const HEARTWOOD_ROD := {"title": "Heartwood Rod", "cost_shards": 0,
	"drop_only": true, "drop_source": "heartwood",
	"drop_chance": HEARTWOOD_DROP_CHANCE,
	"chance_placeholder": true, "requires_furnace": false,
	"hook_bonus_ms": 160, "perfect_bonus_ms": 50,
	"koi_tier_cap": 2, "bite_wait_mult": 0.37, "reel_speed": 2.1}

## Tier 4 (beat Nightmare): epic rod + two nightmare fish.
## Species rows in fishing FISH shape; rarity stays 2 so the
## session tension ladder needs no new rung.
const TIER4_FISH := {
	"nightmare_pike": {"title": "Nightmare Pike", "rarity": 2,
		"bite": "night", "pond_weight": 0.6, "hook_ms": 200},
	"gloom_sturgeon": {"title": "Gloom Sturgeon", "rarity": 2,
		"bite": "dusk", "pond_weight": 0.4, "hook_ms": 200},
}
const TIER4_ROW := {"tier": 4, "gate": "Nightmare",
	"rods": [], "baits": [],
	"fish_pool": ["nightmare_pike", "gloom_sturgeon"],
	"price_gold": 600, "price_shards": 250,
	"price_placeholder": true}

## Full rod ladder with epic appended, existing rows untouched.
static func rod_ladder() -> Dictionary:
	var out := {}
	for rod_id in Gear.ROD_ORDER:
		out[rod_id] = Gear.RODS[rod_id]
	out[HEARTWOOD_ROD_ID] = HEARTWOOD_ROD
	out[EPIC_ROD_ID] = EPIC_ROD
	return out

static func rod_row(rod_id: String) -> Dictionary:
	return rod_ladder().get(rod_id, {})

static func bite_wait_mult(rod_id: String) -> float:
	if rod_id == EPIC_ROD_ID:
		return float(EPIC_ROD["bite_wait_mult"])
	if rod_id == HEARTWOOD_ROD_ID:
		return float(HEARTWOOD_ROD["bite_wait_mult"])
	return {"twig": 1.0, "reed": 0.7, "ironwood": 0.45}.get(rod_id, 1.0)

static func reel_speed(rod_id: String) -> float:
	if rod_id == EPIC_ROD_ID:
		return float(EPIC_ROD["reel_speed"])
	if rod_id == HEARTWOOD_ROD_ID:
		return float(HEARTWOOD_ROD["reel_speed"])
	return {"twig": 1.0, "reed": 1.35, "ironwood": 1.8}.get(rod_id, 1.0)

## Tier row lookup: 0-3 from fish_tiers, 4 from here, anything
## else falls back plainly to tier 0 with fallback flagged.
static func tier_row(tier: int) -> Dictionary:
	if tier == 4:
		return TIER4_ROW.duplicate()
	if tier >= 0 and tier < Tiers.TIERS.size():
		return Tiers.TIERS[tier].duplicate()
	var fallback: Dictionary = Tiers.TIERS[0].duplicate()
	fallback["fallback"] = true
	fallback["requested_tier"] = tier
	return fallback

## Which tier a fish belongs to; unknown fish falls back to -1.
static func fish_tier(fish_id: String) -> int:
	if TIER4_FISH.has(fish_id):
		return 4
	return Tiers.item_tier("fish_pool", fish_id)

static func species_row(fish_id: String) -> Dictionary:
	if TIER4_FISH.has(fish_id):
		return TIER4_FISH[fish_id]
	return Fishing.FISH.get(fish_id, {})

## Gift grant verdict, caller applies. No price, no gate:
## a friendly rival at ally tier grants it (gift_grants law),
## re-grant is a plain no-op.
static func epic_gift_verdict(already_owned: bool) -> Dictionary:
	if already_owned:
		return {"ok": false, "reason": "already_owned",
			"rod_id": EPIC_ROD_ID, "gift_id": EPIC_GIFT_ID,
			"message": "Epic Rod already yours"}
	return {"ok": true, "reason": "", "rod_id": EPIC_ROD_ID,
		"gift_id": EPIC_GIFT_ID, "message": "Epic Rod gifted"}

## Heartwood drop roll, caller applies. Seeded roll in [0,1).
static func heartwood_drop_roll(roll: float,
		already_owned: bool) -> Dictionary:
	if already_owned:
		return {"ok": false, "reason": "already_owned",
			"rod_id": HEARTWOOD_ROD_ID}
	if roll < HEARTWOOD_DROP_CHANCE:
		return {"ok": true, "reason": "", "rod_id": HEARTWOOD_ROD_ID,
			"message": "Heartwood Rod dropped!"}
	return {"ok": false, "reason": "no_drop",
		"rod_id": HEARTWOOD_ROD_ID}

## Pond rod selection as schema wires it: gift epic beats drop
## heartwood beats best owned shop rod; unknown shop falls twig.
static func best_rod(has_epic: bool, has_heartwood: bool,
		shop_rod: String) -> String:
	if has_epic:
		return EPIC_ROD_ID
	if has_heartwood:
		return HEARTWOOD_ROD_ID
	return shop_rod if Gear.RODS.has(shop_rod) else "twig"

## Harvest integration: only heartwood harvest rolls the rod.
## Returns ownership flag schema persists (has_heartwood_rod).
static func heartwood_harvest(kind: String, roll: float,
		owned: bool) -> Dictionary:
	if kind != "heartwood":
		return {"ok": false, "reason": "not_heartwood",
			"has_heartwood_rod": owned}
	var verdict := heartwood_drop_roll(roll, owned)
	verdict["has_heartwood_rod"] = owned or bool(verdict["ok"])
	return verdict

## Ally gift isolation: only friendly disposition at ally tier
## 800+ grants (gift_grants law). Never charges currency.
static func epic_gift_from(entry: Dictionary, owned: bool,
		wallet: Dictionary) -> Dictionary:
	var base := {"has_epic_rod": owned,
		"gold_after": maxi(int(wallet.get("gold", 0)), 0),
		"shards_after": maxi(int(wallet.get("shards", 0)), 0)}
	var disp := str(entry.get("disposition", "enemy"))
	if disp == "nemesis":
		base.merge({"ok": false, "reason": "nemesis_never_grants"})
		return base
	if disp != "friendly":
		base.merge({"ok": false, "reason": "not_friendly_disposition"})
		return base
	if int(entry.get("friendship", 0)) < 800:
		base.merge({"ok": false, "reason": "below_ally_tier"})
		return base
	if owned:
		base.merge({"ok": false, "reason": "already_owned"})
		return base
	base.merge({"ok": true, "reason": "", "has_epic_rod": true}, true)
	return base

## Rod ownership persistence fragment schema merges into meta.
## Season reset keeps rods (only shards/friendships reroll);
## New Game wipe clears both.
static func rod_state(has_epic: bool, has_heartwood: bool) -> Dictionary:
	return {"has_epic_rod": has_epic,
		"has_heartwood_rod": has_heartwood}

static func clean_rod_state(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return rod_state(false, false)
	return rod_state(bool(raw.get("has_epic_rod", false)),
		bool(raw.get("has_heartwood_rod", false)))

static func season_reset_rod_state(state: Dictionary) -> Dictionary:
	return clean_rod_state(state)

static func wiped_rod_state() -> Dictionary:
	return rod_state(false, false)

## Tier-4 catch gate: heartwood drop and gift epic only.
## Shop rods refuse even on a forced winning roll.
static func tier4_reachable(rod_id: String) -> bool:
	return rod_id in [HEARTWOOD_ROD_ID, EPIC_ROD_ID]

static func tier4_roll(rod_id: String, roll: float) -> Dictionary:
	if not tier4_reachable(rod_id):
		return {"ok": false, "reason": "rod_too_weak", "fish_id": ""}
	var total := 0.0
	for fish_id in TIER4_FISH:
		total += float(TIER4_FISH[fish_id]["pond_weight"])
	var pick := clampf(roll, 0.0, 0.999999) * total
	for fish_id in TIER4_FISH:
		pick -= float(TIER4_FISH[fish_id]["pond_weight"])
		if pick < 0.0:
			return {"ok": true, "reason": "", "fish_id": fish_id}
	return {"ok": true, "reason": "", "fish_id": "gloom_sturgeon"}

## Effective tier-4 rate per hour proxy: casts scale with wait,
## land rate with reel speed. Epic out-rates heartwood.
static func tier4_rate(rod_id: String) -> float:
	if not tier4_reachable(rod_id):
		return 0.0
	return reel_speed(rod_id) / bite_wait_mult(rod_id)

## Tier-4 sell prices, same derived shape as fish_market:
## meal_value x2 + rarity x2. Meal values PLACEHOLDER Micheal
## call. No storm/night multiplier exists anywhere in pricing.
const TIER4_MEAL_VALUE := {"nightmare_pike": 4, "gloom_sturgeon": 5}
static func tier4_sell_price(fish_id: String) -> int:
	if not TIER4_FISH.has(fish_id):
		return 0
	return int(TIER4_MEAL_VALUE[fish_id]) * 2 \
		+ int(TIER4_FISH[fish_id]["rarity"]) * 2

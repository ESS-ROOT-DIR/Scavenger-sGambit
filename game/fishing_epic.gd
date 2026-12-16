extends RefCounted
## Epic rod + tier-4 fish design rows, pure data + verdicts.
## Single-sources the existing ladders: rod row shape matches
## fishing_gear RODS, tier row shape matches fish_tiers TIERS,
## species shape matches fishing FISH. Nothing here duplicates
## those tables; schema merges these rows in at wiring time.
##
## PRICES ARE PLACEHOLDERS for Micheal to tune, flagged in rows.
## Economy law kept: gold everyday, Embers lure/trophy, shards
## for rods. Ad gold untouched.

const Gear := preload("res://game/fishing_gear.gd")
const Tiers := preload("res://game/fish_tiers.gd")
const Fishing := preload("res://game/fishing.gd")

## Next rung above Ironwood: hook +200, perfect +60, koi cap
## Phoenix (index 3), bite wait x0.30, reel speed 2.4.
const EPIC_ROD_ID := "epic"
const EPIC_ROD := {"title": "Epic Rod", "cost_shards": 300,
	"requires_furnace": true, "hook_bonus_ms": 200,
	"perfect_bonus_ms": 60, "koi_tier_cap": 3,
	"bite_wait_mult": 0.30, "reel_speed": 2.4,
	"price_placeholder": true}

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
	"rods": [EPIC_ROD_ID], "baits": [],
	"fish_pool": ["nightmare_pike", "gloom_sturgeon"],
	"price_gold": 600, "price_shards": 250,
	"price_placeholder": true}

## Full rod ladder with epic appended, existing rows untouched.
static func rod_ladder() -> Dictionary:
	var out := {}
	for rod_id in Gear.ROD_ORDER:
		out[rod_id] = Gear.RODS[rod_id]
	out[EPIC_ROD_ID] = EPIC_ROD
	return out

static func rod_row(rod_id: String) -> Dictionary:
	return rod_ladder().get(rod_id, {})

static func bite_wait_mult(rod_id: String) -> float:
	if rod_id == EPIC_ROD_ID:
		return float(EPIC_ROD["bite_wait_mult"])
	return {"twig": 1.0, "reed": 0.7, "ironwood": 0.45}.get(rod_id, 1.0)

static func reel_speed(rod_id: String) -> float:
	if rod_id == EPIC_ROD_ID:
		return float(EPIC_ROD["reel_speed"])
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

## Purchase verdict for the epic rod, caller applies. Gate:
## tier 4 open (beat Nightmare) + furnace + shards.
static func epic_purchase_verdict(record: Dictionary,
		wallet: Dictionary, has_furnace: bool) -> Dictionary:
	var shards := maxi(int(wallet.get("shards", 0)), 0)
	var base := {"rod_id": EPIC_ROD_ID,
		"price_shards": int(EPIC_ROD["cost_shards"]),
		"price_placeholder": true, "shards_after": shards}
	if Tiers.max_open_tier(record) < 4:
		base.merge({"ok": false, "reason": "beat_nightmare",
			"message": "Beat Nightmare to unlock the Epic Rod"})
		return base
	if not has_furnace:
		base.merge({"ok": false, "reason": "needs_furnace",
			"message": "Epic Rod needs a built furnace"})
		return base
	if shards < int(EPIC_ROD["cost_shards"]):
		base.merge({"ok": false, "reason": "needs_shards",
			"message": "Need %d shards" % int(EPIC_ROD["cost_shards"])})
		return base
	base.merge({"ok": true, "reason": "",
		"shards_after": shards - int(EPIC_ROD["cost_shards"]),
		"message": "Epic Rod forged"}, true)
	return base

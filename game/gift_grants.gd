extends RefCounted
## Epic friend gift grants: pure caller-applies outcomes.
## Fields single-sourced from meta.gd (has_epic_hoe, can_tier,
## has_sprinkler, has_home_pc, owned_cartridges, WATER_CAN_TIERS)
## and dispositions from rival_state. Flagged plainly: meta has
## no field yet for epic fishing rod or frying pan, so those rows
## grant into a caller-held "gifts" dict until meta grows fields.
## Legendary plot item is the sprinkler (meta's own comment).
##
## Micheal's ruling: epic hoe grant sets has_epic_hoe AND
## can_tier=2, the 24 bucket comes with it. Grants are idempotent
## and never downgrade can_tier. Only a friendly-disposition rival
## at ally tier (800+) grants epic gifts; nemesis never grants.
## Call sites: Claude's farm.gd visit/gift credit, meta save.

const Meta := preload("res://game/meta.gd")

const ALLY_AT := 800
const EPIC_CAN_TIER := 2 ## WATER_CAN_TIERS[2] == 24 charges

const GIFTS := {
	"home_pc": {"title": "Home PC", "field": "has_home_pc"},
	"epic_fishing_rod": {"title": "Epic Fishing Rod", "field": "has_epic_rod"},
	"epic_hoe": {"title": "Epic Hoe and Watering Can", "field": "has_epic_hoe"},
	"epic_frying_pan": {"title": "Epic Frying Pan Cook Set", "field": "has_cook_set"},
	"sprinkler": {"title": "Legendary Sprinkler Plot Tender", "field": "has_sprinkler"},
	"gift_field": {"title": "Gift Field", "field": "gift_field_unlocked"},
	"radio": {"title": "Farm Radio", "field": "has_radio"},
	"victrola": {"title": "Victrola", "field": "has_victrola"},
}

static func can_grant(entry: Dictionary) -> Dictionary:
	var disp := str(entry.get("disposition", "enemy"))
	if disp == "nemesis":
		return {"ok": false, "reason": "nemesis_never_grants"}
	if disp != "friendly":
		return {"ok": false, "reason": "not_friendly_disposition"}
	if int(entry.get("friendship", 0)) < ALLY_AT:
		return {"ok": false, "reason": "below_ally_tier"}
	return {"ok": true, "reason": ""}

## Outcome as data against a meta-shaped dict. set{} holds fields
## the caller writes; already_owned means re-grant changed nothing.
static func grant(meta_like: Dictionary, gift_id: String, entry: Dictionary) -> Dictionary:
	if not GIFTS.has(gift_id):
		return {"gift": gift_id, "granted": false, "reason": "unknown_gift", "set": {}}
	var gate := can_grant(entry)
	if not bool(gate.ok):
		return {"gift": gift_id, "granted": false, "reason": str(gate.reason), "set": {}}
	var set_fields := {}
	var gifts_owned: Dictionary = meta_like.get("gifts", {}) \
		if meta_like.get("gifts") is Dictionary else {}
	var field := str(GIFTS[gift_id].field)
	var owned := bool(meta_like.get(field, false)) if field != "" \
		else bool(gifts_owned.get(gift_id, false))
	if gift_id == "epic_hoe":
		var tier_after := maxi(int(meta_like.get("can_tier", 0)), EPIC_CAN_TIER)
		if owned and int(meta_like.get("can_tier", 0)) >= EPIC_CAN_TIER:
			return {"gift": gift_id, "granted": true, "already_owned": true,
				"reason": "", "set": {}, "can_tier_after": tier_after}
		set_fields["has_epic_hoe"] = true
		set_fields["can_tier"] = tier_after
		return {"gift": gift_id, "granted": true, "already_owned": false,
			"reason": "", "set": set_fields, "can_tier_after": tier_after,
			"bucket_charges": Meta.WATER_CAN_TIERS[tier_after]}
	if owned:
		return {"gift": gift_id, "granted": true, "already_owned": true,
			"reason": "", "set": {}}
	if field != "":
		set_fields[field] = true
	else:
		var next_gifts := gifts_owned.duplicate()
		next_gifts[gift_id] = true
		set_fields["gifts"] = next_gifts
	return {"gift": gift_id, "granted": true, "already_owned": false,
		"reason": "", "set": set_fields}

## Apply an outcome's set{} to a meta-shaped dict, returns it.
## Applying the same outcome twice is a no-op the second time.
static func apply(meta_like: Dictionary, outcome: Dictionary) -> Dictionary:
	for key in outcome.get("set", {}):
		meta_like[key] = outcome.set[key]
	return meta_like

## Cartridge gift: appends to owned_cartridges once, never dupes.
static func grant_cartridge(meta_like: Dictionary, cartridge_id: String,
		entry: Dictionary) -> Dictionary:
	var gate := can_grant(entry)
	if not bool(gate.ok):
		return {"gift": cartridge_id, "granted": false, "reason": str(gate.reason), "set": {}}
	var owned: Array = meta_like.get("owned_cartridges", []) \
		if meta_like.get("owned_cartridges") is Array else []
	if cartridge_id in owned:
		return {"gift": cartridge_id, "granted": true, "already_owned": true, "set": {}}
	var next_owned := owned.duplicate()
	next_owned.append(cartridge_id)
	return {"gift": cartridge_id, "granted": true, "already_owned": false,
		"set": {"owned_cartridges": next_owned}}

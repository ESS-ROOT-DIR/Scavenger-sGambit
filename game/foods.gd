extends RefCounted
## Crafted foods (Micheal 2026-12-16): basic, rare, legendary.
## Buff lasts until death or the last act ends, affects matches
## only, strength climbs by tier. Ad boost doubles the effect of
## an eaten meal. One active food at a time; eating replaces.

const TIERS := {
	"basic": {"title": "Basic Meal", "damage": 0.08, "heal": 0.08,
		"haste": 0.05, "fish": 1, "herbs": 0, "embers": 0},
	"rare": {"title": "Rare Feast", "damage": 0.16, "heal": 0.16,
		"haste": 0.10, "fish": 2, "herbs": 2, "embers": 0},
	"legendary": {"title": "Legendary Banquet", "damage": 0.30,
		"heal": 0.30, "haste": 0.18, "fish": 3, "herbs": 5,
		"embers": 10},
}
const ORDER := ["basic", "rare", "legendary"]

static func effect(tier: String, doubled: bool = false) -> Dictionary:
	var t: Dictionary = TIERS.get(tier, {})
	if t.is_empty():
		return {"damage": 0.0, "heal": 0.0, "haste": 0.0}
	var mult := 2.0 if doubled else 1.0
	return {"damage": float(t["damage"]) * mult,
		"heal": float(t["heal"]) * mult,
		"haste": float(t["haste"]) * mult}

static func can_craft(tier: String, fish: int, herbs: int,
		embers: int, furnace: bool) -> bool:
	var t: Dictionary = TIERS.get(tier, {})
	return furnace and not t.is_empty() and fish >= int(t["fish"]) \
		and herbs >= int(t["herbs"]) and embers >= int(t["embers"])

static func describe(tier: String, doubled: bool = false) -> String:
	var e := effect(tier, doubled)
	var t: Dictionary = TIERS.get(tier, {})
	if t.is_empty():
		return "no food"
	return "%s%s: +%d%% damage, +%d%% healing, +%d%% haste until death or last act" % [
		str(t["title"]), " (ad doubled)" if doubled else "",
		roundi(float(e["damage"]) * 100.0),
		roundi(float(e["heal"]) * 100.0),
		roundi(float(e["haste"]) * 100.0)]

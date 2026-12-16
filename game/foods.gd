extends RefCounted
## Crafted foods (Micheal 2026-12-16): basic, rare, legendary.
## Eaten only at the farm, 25 minute clock begins. Affects
## matches only, strength climbs by tier, best food best stats
## period. Ad triples duration to 75 minutes and then only
## death removes it. Stats never double. One active food.

const TIERS := {
	"basic": {"title": "Basic Meal", "damage": 0.08, "heal": 0.08,
		"haste": 0.05, "fish": 1, "herbs": 0, "embers": 0},
	"rare": {"title": "Rare Feast", "damage": 0.16, "heal": 0.16,
		"haste": 0.10, "fish": 2, "herbs": 2, "embers": 0},
	"legendary": {"title": "Legendary Banquet", "damage": 0.30,
		"heal": 0.30, "haste": 0.18, "fish": 3, "herbs": 5,
		"embers": 10},
}
const BASE_DURATION_SEC := 1500
const AD_DURATION_SEC := 4500
## Endless achievement (~1h skilled feat): +length bonus to
## all foods, same as ad boost. Base 75, ad triples to 225.
const ENDLESS_DURATION_SEC := 4500
const ENDLESS_AD_DURATION_SEC := 13500

static func duration_sec(endless_bonus: bool, ad: bool) -> int:
	if endless_bonus:
		return ENDLESS_AD_DURATION_SEC if ad else ENDLESS_DURATION_SEC
	return AD_DURATION_SEC if ad else BASE_DURATION_SEC
const ORDER := ["basic", "rare", "legendary"]

static func effect(tier: String) -> Dictionary:
	var t: Dictionary = TIERS.get(tier, {})
	if t.is_empty():
		return {"damage": 0.0, "heal": 0.0, "haste": 0.0}
	return {"damage": float(t["damage"]), "heal": float(t["heal"]),
		"haste": float(t["haste"])}

static func can_craft(tier: String, fish: int, herbs: int,
		embers: int, furnace: bool) -> bool:
	var t: Dictionary = TIERS.get(tier, {})
	return furnace and not t.is_empty() and fish >= int(t["fish"]) \
		and herbs >= int(t["herbs"]) and embers >= int(t["embers"])

static func describe(tier: String, ad_extended: bool = false) -> String:
	var e := effect(tier)
	var t: Dictionary = TIERS.get(tier, {})
	if t.is_empty():
		return "no food"
	return "%s: +%d%% damage, +%d%% healing, +%d%% haste, %s" % [
		str(t["title"]), roundi(float(e["damage"]) * 100.0),
		roundi(float(e["heal"]) * 100.0),
		roundi(float(e["haste"]) * 100.0),
		"75 min, removed only by death" if ad_extended else "25 min"]

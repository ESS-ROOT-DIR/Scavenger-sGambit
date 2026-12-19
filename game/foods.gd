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
## Endless achievement reward is eating anytime, in matches or
## endless (Micheal 2026-12-16). Duration stays 25, ad 75.
## No 225.
static func duration_sec(ad: bool) -> int:
	return AD_DURATION_SEC if ad else BASE_DURATION_SEC
const ORDER := ["basic", "rare", "legendary"]

const FarmRecipes := preload("res://game/farm_recipes.gd")
static func effect(tier: String, affixes: Array = []) -> Dictionary:
	var t: Dictionary = TIERS.get(tier, {})
	if t.is_empty():
		return {"damage": 0.0, "heal": 0.0, "haste": 0.0}
	var out := {"damage": float(t["damage"]), "heal": float(t["heal"]),
		"haste": float(t["haste"])}
	for a in affixes:
		for key in out:
			out[key] = float(out[key]) + float(a.get(key, 0.0))
	return out

## Recipes ungated by the forge (Micheal 2026-12-19):
## meals bake at the hut brick oven from day one. The
## furnace argument stays for caller shape, ignored.
static func can_craft(tier: String, fish: int, herbs: int,
		embers: int, _furnace: bool = true) -> bool:
	var t: Dictionary = TIERS.get(tier, {})
	return not t.is_empty() and fish >= int(t["fish"]) \
		and herbs >= int(t["herbs"]) and embers >= int(t["embers"])

static func describe(tier: String, ad_extended: bool = false, item: Dictionary = {}) -> String:
	var e := effect(tier, item.get("affixes", []))
	var t: Dictionary = TIERS.get(tier, {})
	if t.is_empty():
		return "no food"
	return "%s %s: +%d%% damage, +%d%% healing, +%d%% haste, %s" % [
		FarmRecipes.item_label(item) if not item.is_empty() else "Grey", str(t["title"]), roundi(float(e["damage"]) * 100.0),
		roundi(float(e["heal"]) * 100.0),
		roundi(float(e["haste"]) * 100.0),
		"75 min, removed only by death" if ad_extended else "25 min"]

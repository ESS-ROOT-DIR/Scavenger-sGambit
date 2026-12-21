extends RefCounted
## Crafted foods (Micheal 2026-12-16; clocks 2026-12-19):
## basic, rare, legendary. Fish dinners per tier (round
## sixty-one): grey fish (chub/perch) makes Basic, mid
## fish (carp/eel) makes Rare, rare fish (catfish) makes
## Legendary; higher fish always makes lower food, lower
## fish never makes higher. Koi never cooks. Foods cost
## no embers, that is elixirs (Micheal 05:07). Meals run
## 20 minutes, elixirs
## 60. Both persist through death and tick while the game
## is closed (unix clock). Ad triples the clock: meal 60,
## elixir 180. Stats never double. One active food.

const TIERS := {
	"basic": {"title": "Basic Meal", "station": "grill",
		"damage": 0.08, "heal": 0.08,
		"haste": 0.05, "fish": 1, "fish_tier": 0,
		"herbs": 0, "embers": 0},
	"rare": {"title": "Rare Feast", "station": "grill",
		"damage": 0.16, "heal": 0.16,
		"haste": 0.10, "fish": 2, "fish_tier": 1,
		"herbs": 2, "embers": 0},
	"legendary": {"title": "Legendary Banquet",
		"station": "oven", "damage": 0.30,
		"heal": 0.30, "haste": 0.18, "fish": 3,
		"fish_tier": 2, "herbs": 5, "embers": 0},
}
const BASE_DURATION_SEC := 1200 ## meal 20 min
const AD_DURATION_SEC := 3600 ## meal ad-tripled 60 min
const ELIXIR_BASE_DURATION_SEC := 3600 ## elixir 60 min
const ELIXIR_AD_DURATION_SEC := 10800 ## elixir ad 180 min
static func duration_sec(ad: bool) -> int:
	return AD_DURATION_SEC if ad else BASE_DURATION_SEC
static func elixir_duration_sec(ad: bool) -> int:
	return ELIXIR_AD_DURATION_SEC if ad \
		else ELIXIR_BASE_DURATION_SEC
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

## Station balance (Micheal 2026-12-20): fish meals
## grill, the banquet bakes. Unknown tier reads oven.
static func station_of(tier: String) -> String:
	return str(TIERS.get(tier, {}).get("station", "oven"))

## Fish tier from pond rarity: grey 0 chub/perch, mid 1
## carp/eel, rare 2 catfish and tier-4 fish. Koi -1:
## never cooks at any tier.
const FISH_TIERS := {"chub": 0, "perch": 0, "carp": 1,
	"eel": 1, "catfish": 2, "nightmare_pike": 2,
	"gloom_sturgeon": 2, "ember_koi": -1}
const FISH_TIER_NAMES := ["grey fish (chub/perch or better)",
	"mid-tier fish (carp/eel or better)",
	"rare fish (catfish or better)"]
static func fish_tier_of(fish_id: String) -> int:
	return int(FISH_TIERS.get(fish_id, -1))
static func min_fish_tier(tier: String) -> int:
	return int(TIERS.get(tier, {}).get("fish_tier", 0))
static func eligible_fish_count(stock: Dictionary,
		min_tier: int) -> int:
	var n := 0
	for id in stock:
		if fish_tier_of(str(id)) >= min_tier:
			n += int(stock[id])
	return n
## Stock-aware craft gate: fish in hand must meet the
## dinner's tier. No ember cost, foods never cost embers.
static func can_craft_stock(tier: String, stock: Dictionary,
		herbs: int) -> bool:
	var t: Dictionary = TIERS.get(tier, {})
	return not t.is_empty() \
		and eligible_fish_count(stock, min_fish_tier(tier)) \
			>= int(t["fish"]) \
		and herbs >= int(t["herbs"])
## Recipe popup text: exact fish tier, grasses, no embers.
static func recipe_text(tier: String) -> String:
	var t: Dictionary = TIERS.get(tier, {})
	if t.is_empty():
		return "no food"
	var parts: Array[String] = ["%d %s" % [int(t["fish"]),
		FISH_TIER_NAMES[clampi(min_fish_tier(tier), 0, 2)]]]
	if int(t["herbs"]) > 0:
		parts.append("%d grasses" % int(t["herbs"]))
	return ", ".join(parts)

## Recipes ungated by the forge (Micheal 2026-12-19):
## meals cook at the tiki hut from day one. The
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
		"60 min (ad tripled)" if ad_extended else "20 min"]

## Succinct menu row (Micheal 2026-12-20 09:10 EST):
## what you are making, no owned-ingredient counts.
static func menu_text(tier: String) -> String:
	var t: Dictionary = TIERS.get(tier, {})
	if t.is_empty():
		return "no food"
	var e := effect(tier)
	return "🍽️ %s — %s, +%d%% damage, +%d%% healing, +%d%% haste · 20 min" % [
		str(t["title"]),
		FISH_TIER_NAMES[clampi(min_fish_tier(tier), 0, 2)],
		roundi(float(e["damage"]) * 100.0),
		roundi(float(e["heal"]) * 100.0),
		roundi(float(e["haste"]) * 100.0)]

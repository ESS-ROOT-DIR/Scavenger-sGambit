extends RefCounted
## Crafted foods (Micheal 2026-12-16; clocks 2026-12-19):
## basic, rare, legendary oven meals baked from grilled
## fish (round sixty-three chain). Higher fish grills
## lower, lower fish never grills higher. Koi never
## cooks. Foods cost no embers, that is elixirs. Meals run
## 20 minutes, elixirs
## 60. Both persist through death and tick while the game
## is closed (unix clock). Ad triples the clock: meal 60,
## elixir 180. Stats never double. One active food.

## Recipe chain (Micheal 2026-12-21 05:55 EST):
## cook on the grill, make meals in the oven. Only
## the basic fish dish is grey fish + herbs, real
## cooking; harder fish carries more recipe. Grey
## cooked fish feeds green meals, green feeds blue,
## blue feeds legendary. 3-5 ingredients per dish.
const GRILLED := {
	"grey": {"title": "Grilled Fish", "fish_tier": 0,
		"ingredients": {"herb": 2}},
	"green": {"title": "Grilled Green Fish",
		"fish_tier": 1,
		"ingredients": {"herb": 2, "swift_mint": 1}},
	"blue": {"title": "Grilled Blue Fish",
		"fish_tier": 2,
		"ingredients": {"herb": 2, "shadow_cap": 1,
			"frost_mint": 1}},
}
const GRILLED_ORDER := ["grey", "green", "blue"]
const COOKED_KEYS := ["grilled_fish_grey",
	"grilled_fish_green", "grilled_fish_blue"]
const COOKED_NAMES := ["grilled grey fish",
	"grilled green fish", "grilled blue fish"]
const TIERS := {
	# Boosted ladder (Micheal 2026-12-21 08:18 EST):
	# the 3-fish meal read too similar to plain grilled
	# fish, which granted this same basic buff. Basic
	# 14/14/8 shaping, rare and legendary step up so
	# every rung stays distinct.
	"basic": {"title": "Basic Meal", "station": "oven",
		"damage": 0.14, "heal": 0.14,
		"haste": 0.08, "cooked": 3, "cooked_tier": 0,
		"ingredients": {"gold_wheat": 1, "herb": 1},
		"embers": 0},
	"rare": {"title": "Rare Feast", "station": "oven",
		"damage": 0.22, "heal": 0.22,
		"haste": 0.13, "cooked": 3, "cooked_tier": 1,
		"ingredients": {"gold_wheat": 1,
			"ember_pepper": 1, "shadow_cap": 1},
		"embers": 0},
	"legendary": {"title": "Legendary Banquet",
		"station": "oven", "damage": 0.36,
		"heal": 0.36, "haste": 0.20, "cooked": 3,
		"cooked_tier": 2,
		"ingredients": {"gold_wheat": 1,
			"ember_pepper": 1, "shadow_cap": 1,
			"swift_mint": 1},
		"embers": 0},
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

## Meals bake in the oven (Micheal 2026-12-21):
## cook on the grill, make meals in the oven.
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
static func min_fish_tier(grilled: String) -> int:
	return int(GRILLED.get(grilled, {}).get("fish_tier", 0))
static func eligible_fish_count(stock: Dictionary,
		min_tier: int) -> int:
	var n := 0
	for id in stock:
		if fish_tier_of(str(id)) >= min_tier:
			n += int(stock[id])
	return n
static func _supports_ok(ingredients: Dictionary,
		crop_stock: Dictionary, herbs: int) -> bool:
	for kind in ingredients:
		var have := herbs if kind == "herb" \
			else int(crop_stock.get(kind, 0))
		if have < int(ingredients[kind]):
			return false
	return true
static func _spend_supports(ingredients: Dictionary,
		crop_stock: Dictionary, herbs: int) -> int:
	for kind in ingredients:
		if kind == "herb":
			herbs -= int(ingredients[kind])
		else:
			crop_stock[kind] = int(
				crop_stock.get(kind, 0)) \
				- int(ingredients[kind])
	return herbs
## Grill gate: raw fish must meet the grilled tier,
## supports in hand. Foods never cost embers.
static func can_grill_stock(grilled: String,
		fish_stock: Dictionary, crop_stock: Dictionary,
		herbs: int) -> bool:
	var g: Dictionary = GRILLED.get(grilled, {})
	return not g.is_empty() \
		and eligible_fish_count(fish_stock,
			min_fish_tier(grilled)) >= 1 \
		and _supports_ok(g["ingredients"],
			crop_stock, herbs)
static func spend_grill(grilled: String,
		crop_stock: Dictionary, herbs: int) -> int:
	return _spend_supports(
		GRILLED[grilled]["ingredients"], crop_stock, herbs)
static func cooked_key(grilled: String) -> String:
	return "grilled_fish_" + grilled
static func eligible_cooked_count(crop_stock: Dictionary,
		min_tier: int) -> int:
	var n := 0
	for t in range(min_tier, 3):
		n += int(crop_stock.get(COOKED_KEYS[t], 0))
	return n
## Oven meal gate: 3 cooked fish of the tier below
## (higher cooked substitutes, lower never) plus
## supports. No ember cost, foods never cost embers.
static func can_craft_stock(tier: String,
		crop_stock: Dictionary, herbs: int) -> bool:
	var t: Dictionary = TIERS.get(tier, {})
	return not t.is_empty() \
		and eligible_cooked_count(crop_stock,
			int(t["cooked_tier"])) >= int(t["cooked"]) \
		and _supports_ok(t["ingredients"],
			crop_stock, herbs)
## Spend a meal: lowest eligible cooked first, then
## supports. Returns new herbs; refusal spends
## nothing and returns herbs unchanged.
static func spend_meal(tier: String,
		crop_stock: Dictionary, herbs: int) -> int:
	if not can_craft_stock(tier, crop_stock, herbs):
		return herbs
	var t: Dictionary = TIERS[tier]
	var need := int(t["cooked"])
	for ct in range(int(t["cooked_tier"]), 3):
		var key: String = COOKED_KEYS[ct]
		var take := mini(need,
			int(crop_stock.get(key, 0)))
		crop_stock[key] = int(
			crop_stock.get(key, 0)) - take
		need -= take
		if need <= 0: break
	return _spend_supports(t["ingredients"],
		crop_stock, herbs)
static func _ingredient_parts(
		ingredients: Dictionary) -> Array[String]:
	var parts: Array[String] = []
	for kind in ingredients:
		# One name (Micheal 2026-12-21): the herb
		# resource reads herb/herbs, never grasses.
		var label := ("herb" if int(
			ingredients[kind]) == 1 else "herbs") \
			if kind == "herb" \
			else str(kind).replace("_", " ")
		parts.append("%d %s" % [
			int(ingredients[kind]), label])
	return parts
## Recipe popup text: the chain, just the recipe.
static func grill_recipe_text(grilled: String) -> String:
	var g: Dictionary = GRILLED.get(grilled, {})
	if g.is_empty():
		return "no dish"
	var parts: Array[String] = ["1 %s" % FISH_TIER_NAMES[
		clampi(min_fish_tier(grilled), 0, 2)]]
	parts.append_array(_ingredient_parts(g["ingredients"]))
	return ", ".join(parts)
static func recipe_text(tier: String) -> String:
	var t: Dictionary = TIERS.get(tier, {})
	if t.is_empty():
		return "no food"
	var parts: Array[String] = ["%d %s (or better)" % [
		int(t["cooked"]),
		COOKED_NAMES[int(t["cooked_tier"])]]]
	parts.append_array(_ingredient_parts(t["ingredients"]))
	return ", ".join(parts)

## Recipes ungated by the forge (Micheal 2026-12-19):
## meals cook at the tiki hut from day one. The
## furnace argument stays for caller shape, ignored.
static func can_craft(tier: String, cooked: int,
		herbs: int, _embers: int,
		_furnace: bool = true) -> bool:
	var t: Dictionary = TIERS.get(tier, {})
	if t.is_empty() or cooked < int(t["cooked"]):
		return false
	# Legacy count gate: herbs cover herb supports,
	# other supports are the stock gate's business.
	return herbs >= int(t["ingredients"].get("herb", 0))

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
	return "🍽️ %s — baked from %s, +%d%% damage, +%d%% healing, +%d%% haste · 20 min" % [
		str(t["title"]),
		COOKED_NAMES[int(t["cooked_tier"])],
		roundi(float(e["damage"]) * 100.0),
		roundi(float(e["heal"]) * 100.0),
		roundi(float(e["haste"]) * 100.0)]

## Succinct grilled row: what you are making, no
## owned counts. Grey dish is the basic fish dinner.
static func grill_menu_text(grilled: String) -> String:
	var g: Dictionary = GRILLED.get(grilled, {})
	if g.is_empty():
		return "no dish"
	if grilled == "grey":
		return "🔥 Grilled Fish — basic fish dish, eat it or bake 3 into a meal"
	return "🔥 %s — grill %s, bake 3 into the next meal" % [
		str(g["title"]),
		FISH_TIER_NAMES[clampi(min_fish_tier(grilled), 0, 2)]]

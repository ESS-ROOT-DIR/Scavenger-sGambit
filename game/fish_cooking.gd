extends RefCounted
const SaveClean := preload("res://addons/save_clean/save_clean.gd")
## Fish cooking and meal buffs, caller-applies style. No nodes, no
## clock, no meta. This module owns recipes, the cooked-meal pantry,
## and the one active meal buff; the caller owns fish stock and
## applying buff numbers to the player.
##
## Meal counts are single-sourced from fish_log.gd meal_value, never
## restated here. Buff kinds match the existing meal affixes:
## damage is of_embers, heal is of_the_furnace, haste joins them.
## One meal buff at a time, scope one act, eating replaces.
##
## Ember Koi never cooks, at any tier. It is embers and a trophy;
## there is deliberately no koi recipe to misclick. Pinned in
## tests/test_fish_cooking.gd.

const Fishing := preload("res://game/fishing.gd")
const FishLog := preload("res://game/fish_log.gd")

const VERSION := 1
const BUFF_KINDS := ["damage", "heal", "haste"]

## One recipe per cookable species. Recipe tier is the fish_log meal
## value (1 commons, 2 carp/eel, 3 catfish), read at runtime, so the
## conversion numbers live in exactly one place. strength_pct is the
## buff the caller applies for duration_acts; heal_pct is the
## instant heal on eating, base meal heal included.
const RECIPES := {
	"minnow": {"title": "Pond Skewer", "buff_kind": "heal",
		"strength_pct": 10, "heal_pct": 20, "duration_acts": 1},
	"perch": {"title": "Perch Fry", "buff_kind": "damage",
		"strength_pct": 8, "heal_pct": 20, "duration_acts": 1},
	"carp": {"title": "Carp Stew", "buff_kind": "heal",
		"strength_pct": 18, "heal_pct": 25, "duration_acts": 1},
	"eel": {"title": "Eel Glaze", "buff_kind": "haste",
		"strength_pct": 12, "heal_pct": 20, "duration_acts": 1},
	"catfish": {"title": "Catfish Feast", "buff_kind": "damage",
		"strength_pct": 15, "heal_pct": 30, "duration_acts": 1},
}

var pantry := {} ## recipe id (species id) -> cooked meals ready
var active_buff := {} ## {recipe_id, kind, strength_pct, heal_pct, acts_left}
var cooked_total := 0
var eaten_total := 0

static func recipe_ok(fish_id: String) -> bool:
	return RECIPES.has(fish_id)

## Meal count comes from fish_log, always.
static func meal_value(fish_id: String) -> int:
	return FishLog.meal_value(fish_id)

static func recipe_tier(fish_id: String) -> int:
	return FishLog.meal_value(fish_id) if RECIPES.has(fish_id) else 0

func pantry_count(recipe_id: String) -> int:
	return int(pantry.get(recipe_id, 0))

func pantry_total() -> int:
	var n := 0
	for id in RECIPES:
		n += pantry_count(id)
	return n

## --- Cooking: quote against stock, caller spends fish, confirm ---

func quote_cook(fish_stock: Dictionary, fish_id: String,
		count: int = 1) -> Dictionary:
	if fish_id == "ember_koi":
		return {"ok": false, "reason": "koi_never_cooks",
			"fish_id": fish_id, "meals_gained": 0}
	if not RECIPES.has(fish_id):
		return {"ok": false, "reason": "unknown_recipe",
			"fish_id": fish_id, "meals_gained": 0}
	var wanted := maxi(count, 0)
	var available := _clean_count(fish_stock.get(fish_id, 0))
	var cooked := mini(wanted, available)
	return {"ok": cooked > 0,
		"reason": "" if cooked > 0 else "no_fish",
		"fish_id": fish_id, "recipe_id": fish_id,
		"title": str(RECIPES[fish_id]["title"]),
		"fish_spent": cooked,
		"meals_gained": cooked * meal_value(fish_id)}

## Record meals the caller has already taken fish for.
func confirm_cook(quote: Dictionary) -> Dictionary:
	if not bool(quote.get("ok", false)):
		return {"ok": false, "reason": "quote_not_ok"}
	var recipe_id := str(quote.get("recipe_id", ""))
	if not RECIPES.has(recipe_id):
		return {"ok": false, "reason": "unknown_recipe"}
	var gained := int(quote.get("meals_gained", 0))
	if gained <= 0:
		return {"ok": false, "reason": "quote_not_ok"}
	pantry[recipe_id] = pantry_count(recipe_id) + gained
	cooked_total += gained
	return {"ok": true, "reason": "", "recipe_id": recipe_id,
		"meals_gained": gained, "pantry": pantry_count(recipe_id)}

## --- Eating: one buff at a time, caller applies the numbers ---

func eat(recipe_id: String) -> Dictionary:
	if recipe_id == "ember_koi":
		return {"ok": false, "reason": "koi_never_cooks"}
	if not RECIPES.has(recipe_id):
		return {"ok": false, "reason": "unknown_recipe"}
	if pantry_count(recipe_id) <= 0:
		return {"ok": false, "reason": "pantry_empty"}
	pantry[recipe_id] = pantry_count(recipe_id) - 1
	if int(pantry[recipe_id]) == 0:
		pantry.erase(recipe_id)
	var replaced: Dictionary = active_buff.duplicate()
	active_buff = _buff_for(recipe_id)
	eaten_total += 1
	return {"ok": true, "reason": "", "recipe_id": recipe_id,
		"buff": active_buff.duplicate(), "replaced": replaced,
		"pantry_remaining": pantry_count(recipe_id)}

static func _buff_for(recipe_id: String) -> Dictionary:
	var recipe: Dictionary = RECIPES[recipe_id]
	return {"recipe_id": recipe_id, "title": str(recipe["title"]),
		"kind": str(recipe["buff_kind"]),
		"strength_pct": int(recipe["strength_pct"]),
		"heal_pct": int(recipe["heal_pct"]),
		"acts_left": int(recipe["duration_acts"])}

## Act end (or death) clears the buff. Returns what expired.
func clear_buff() -> Dictionary:
	var expired: Dictionary = active_buff.duplicate()
	active_buff = {}
	return {"expired": expired, "had_buff": not expired.is_empty()}

func has_buff() -> bool:
	return not active_buff.is_empty()

## --- Kitchen rows for UI, pond order, koi shown as trophy ---

func recipe_rows(fish_stock: Dictionary) -> Array:
	var out: Array = []
	for fish_id in Fishing.ORDER:
		if fish_id == "ember_koi":
			out.append({"id": fish_id,
				"title": str(Fishing.FISH[fish_id]["title"]),
				"cookable": false, "reason": "koi_never_cooks",
				"meal_value": meal_value(fish_id),
				"fish_stock": _clean_count(fish_stock.get(fish_id, 0)),
				"pantry": 0})
			continue
		var recipe: Dictionary = RECIPES[fish_id]
		out.append({"id": fish_id, "title": str(recipe["title"]),
			"cookable": true, "reason": "",
			"tier": recipe_tier(fish_id),
			"meal_value": meal_value(fish_id),
			"buff_kind": str(recipe["buff_kind"]),
			"strength_pct": int(recipe["strength_pct"]),
			"heal_pct": int(recipe["heal_pct"]),
			"duration_acts": int(recipe["duration_acts"]),
			"fish_stock": _clean_count(fish_stock.get(fish_id, 0)),
			"pantry": pantry_count(fish_id),
			"can_cook": _clean_count(fish_stock.get(fish_id, 0)) > 0})
	return out

## --- Serialize / clean seam for meta later ---

func serialize() -> Dictionary:
	return {"version": VERSION, "pantry": pantry.duplicate(),
		"active_buff": {"recipe_id": str(active_buff.get("recipe_id", "")),
			"acts_left": int(active_buff.get("acts_left", 0))},
		"cooked_total": cooked_total, "eaten_total": eaten_total}

## Clean a parsed save fragment. Unknown recipes drop from the
## pantry; the active buff is rebuilt from the recipe table, never
## trusted from the save, so a tampered strength cannot survive.
func apply_parsed(raw: Variant) -> void:
	pantry = {}
	active_buff = {}
	cooked_total = 0
	eaten_total = 0
	if not raw is Dictionary:
		return
	var raw_pantry: Variant = raw.get("pantry", {})
	if raw_pantry is Dictionary:
		for recipe_id in RECIPES:
			var n := _clean_count(raw_pantry.get(recipe_id, 0))
			if n > 0:
				pantry[recipe_id] = n
	cooked_total = _clean_count(raw.get("cooked_total", 0))
	eaten_total = _clean_count(raw.get("eaten_total", 0))
	var raw_buff: Variant = raw.get("active_buff", {})
	if raw_buff is Dictionary:
		var recipe_id := str(raw_buff.get("recipe_id", ""))
		if RECIPES.has(recipe_id):
			active_buff = _buff_for(recipe_id)
			active_buff["acts_left"] = clampi(
				_clean_count(raw_buff.get("acts_left", 0)), 1,
				int(RECIPES[recipe_id]["duration_acts"]))

static func _clean_count(raw: Variant) -> int:
	return SaveClean.clamped_int(raw, 0, 999999)

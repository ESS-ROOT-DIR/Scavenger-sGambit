extends RefCounted
## Meal affix roll helper, caller-applies style. Given a cooked
## meal's source, derive its affix deterministically and hand the
## cook site an outcome it stores verbatim. No nodes, no clock, no
## meta. Rolled once at cook time, never rerolled on eat.
##
## The pool, gates, weights, and potency all live in affixes.gd.
## This file adds only meal-source validation and stacking against
## the meal affix already stored. No duplicated affix table, pinned
## in tests/test_meal_affix_roll.gd.

const Affixes := preload("res://game/affixes.gd")
const Cooking := preload("res://game/fish_cooking.gd")
const Crops := preload("res://game/crop_progression.gd")

## Same seed derivation the cook site already uses, so a save plus
## its meal count reproduces the same roll.
static func derive_seed(runs: int, meals_cooked: int) -> int:
	return runs * 7919 + meals_cooked * 104729

## Roll for a fish meal. Species must have a cooking recipe, which
## is what keeps Ember Koi out: koi never cooks, so it never rolls.
static func roll_for_fish_meal(seed_value: int, species: String,
		existing_label: String = "") -> Dictionary:
	if species == "ember_koi":
		return {"ok": false, "reason": "koi_never_cooks"}
	if not Cooking.recipe_ok(species):
		return {"ok": false, "reason": "unknown_recipe"}
	return _outcome(Affixes.roll_seeded(seed_value, "fish", species),
		existing_label)

## Roll for a crop meal from the harvested crop and its seed rarity.
static func roll_for_crop_meal(seed_value: int, crop_kind: String,
		crop_rarity: String = "common",
		existing_label: String = "") -> Dictionary:
	if not Crops.CROPS.has(crop_kind):
		return {"ok": false, "reason": "unknown_crop"}
	return _outcome(Affixes.roll_seeded(seed_value, "crop", crop_kind,
		crop_rarity), existing_label)

## Roll for a crop cooking recipe. Source is the recipe's primary
## ingredient, first in its ingredient list. Alchemy is not a meal
## and does not roll here.
static func roll_for_crop_recipe(seed_value: int, recipe_id: String,
		crop_rarity: String = "common",
		existing_label: String = "") -> Dictionary:
	if not Crops.RECIPES.has(recipe_id):
		return {"ok": false, "reason": "unknown_recipe"}
	var recipe: Dictionary = Crops.RECIPES[recipe_id]
	if str(recipe.get("station", "")) != "cooking":
		return {"ok": false, "reason": "not_a_meal"}
	var ingredients: Dictionary = recipe.get("ingredients", {})
	if ingredients.is_empty():
		return {"ok": false, "reason": "unknown_recipe"}
	var primary := str(ingredients.keys()[0])
	var outcome := roll_for_crop_meal(seed_value, primary, crop_rarity,
		existing_label)
	if outcome.get("ok", false):
		outcome["recipe_id"] = recipe_id
	return outcome

## Stack a fresh roll against the stored meal affix. Same kind
## stacks through the affixes cap and the label carries the total.
## Different kind replaces, one meal buff at a time, and the outcome
## says what it replaced. Empty or unreadable existing label means
## the fresh roll stands alone.
static func _outcome(rolled: Dictionary,
		existing_label: String) -> Dictionary:
	if not rolled.get("ok", false):
		return rolled
	var outcome := rolled.duplicate()
	outcome["meal_affix_label"] = str(rolled["label"])
	outcome["stacked"] = false
	outcome["replaced_label"] = ""
	if existing_label == "":
		return outcome
	var existing: Dictionary = Affixes.parse_label(existing_label)
	if not existing.get("ok", false):
		return outcome
	if str(existing["kind"]) == str(rolled["kind"]):
		var total := Affixes.stack_potency(existing, rolled)
		outcome["potency_pct"] = total
		outcome["meal_affix_label"] = Affixes.label(
			str(rolled["affix_id"]), total)
		outcome["label"] = outcome["meal_affix_label"]
		outcome["stacked"] = true
	else:
		outcome["replaced_label"] = existing_label
	return outcome

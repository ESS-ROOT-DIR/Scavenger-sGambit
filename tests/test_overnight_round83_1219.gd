extends SceneTree
## Round eighty-three (Micheal 2026-12-21 13:57 EST):
## "did we remove grasses for herbs? that's fine,
## but we need to ensure grasses in recipes change
## to herbs or something."
## Audit: the resource id was already "herb" in
## every recipe, node, and stock; only display text
## still said grasses. One name everywhere: herbs.
const Foods := preload("res://game/foods.gd")
const FarmRecipes := preload(
	"res://game/farm_recipes.gd")
const BagNames := preload(
	"res://addons/crafting_hotbar_toolkit/crafting_hotbar_toolkit.gd")
const MiniQuests := preload(
	"res://game/mini_quests.gd")
var failures := 0
func check(n: String, ok: bool,
		d: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + n
		+ ("" if ok else " " + str(d)))
	if not ok: failures += 1
func _init() -> void:
	await process_frame
	var grill := Foods.grill_recipe_text("grey")
	check("grill recipe says herbs",
		grill.find("2 herbs") >= 0
		and grill.find("grass") < 0, grill)
	var basic := Foods.recipe_text("basic")
	check("oven recipe says one herb",
		basic.find("1 herb") >= 0
		and basic.find("grass") < 0, basic)
	var meal := FarmRecipes.ingredients_text(
		"herb_meal")
	check("farm recipe says herbs",
		meal.find("2 herbs") >= 0
		and meal.find("grass") < 0, meal)
	var loaf := FarmRecipes.ingredients_text(
		"golden_loaf")
	check("farm recipe says one herb",
		loaf.find("1 herb") >= 0
		and loaf.find("grass") < 0, loaf)
	var bag_herb := ""
	for row in BagNames.new().bag_item_names:
		if str(row[0]) == "herb":
			bag_herb = str(row[1])
	check("bag names herbs", bag_herb == "Herbs",
		bag_herb)
	check("mini quest names herbs",
		str(MiniQuests.quest("herb").get(
			"title", "")) == "Herbs",
		MiniQuests.quest("herb"))
	# Positive controls: elixirs still carry no herb
	# at all (round sixty-five law), and the herb
	# ingredient itself still gates and spends.
	var frost := FarmRecipes.ingredients_text(
		"frost_ward")
	check("elixir still no herbs control",
		frost.find("herb") < 0
		and frost.find("grass") < 0, frost)
	var stock := {"gold_wheat": 1, "berry": 1}
	check("herb ingredient still spends control",
		FarmRecipes.can_craft("herb_meal",
			stock, 2)
		and FarmRecipes.spend("herb_meal",
			stock, 2) == 0, stock)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

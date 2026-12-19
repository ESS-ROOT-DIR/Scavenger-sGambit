extends SceneTree
const Meta := preload("res://game/meta.gd")
const Recipes := preload("res://game/farm_recipes.gd")
const Foods := preload("res://game/foods.gd")
const Status := preload("res://game/farm_status.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1219
	check("rarity affix counts grey green rare legendary",
		Recipes.roll_affixes("grey", rng).is_empty()
		and Recipes.roll_affixes("green", rng).size() == 1
		and Recipes.roll_affixes("rare", rng).size() == 2
		and Recipes.roll_affixes("legendary", rng).size() == 3)
	var meta = Meta.new()
	var recipe := meta.add_consumable("recipe", "fire_elixir", rng)
	check("craft recipe stock instance sync", meta.recipe_items.size() == 1
		and int(meta.recipe_stock.fire_elixir) == 1
		and Recipes.RARITIES.has(recipe.rarity)
		and recipe.affixes.size() == int(Recipes.RARITIES[recipe.rarity]))
	var food := meta.add_consumable("food", "basic", rng)
	check("craft food stock instance sync", meta.food_items.size() == 1
		and int(meta.food_stock.basic) == 1 and food.tier == "basic")
	var potion := meta.add_consumable("potion", "battle_elixir", rng)
	check("brew elixir stock instance sync", meta.potion_items.size() == 1
		and meta.potions == 1 and potion.id == "battle_elixir")
	# Deterministic legendary active items prove effect/panel, grey is control.
	var affixes := Recipes.clean_affixes(
		["of_ruin", "of_haste", "of_the_bear"], "legendary")
	meta.active_recipe = "fire_elixir"
	meta.active_recipe_rarity = "legendary"
	meta.active_recipe_affixes = affixes
	meta.active_recipe_until = 2000000000
	var base := Recipes.effect("fire_elixir")
	var boosted := Recipes.effect("fire_elixir", false, affixes)
	check("recipe affixes raise damage haste heal",
		boosted.damage > base.damage and boosted.haste > base.haste
		and boosted.heal > base.heal)
	check("grey recipe control no affix lift",
		Recipes.effect("fire_elixir", false, []).damage == base.damage)
	meta.active_food = "basic"
	meta.active_food_rarity = "legendary"
	meta.active_food_affixes = affixes
	meta.active_food_until = 2000000000
	check("food affixes raise effect",
		Foods.effect("basic", affixes).damage > Foods.effect("basic").damage)
	meta.active_elixir_rarity = "legendary"
	meta.active_elixir_affixes = affixes
	meta.active_elixir_until = 2000000000
	var lines := Status.buff_lines(meta, 1000)
	check("panel names rarity affixes all three", lines.size() == 3
		and "Legendary of Ruin" in str(lines[0])
		and "Legendary of Ruin" in str(lines[1])
		and "Legendary of Ruin" in str(lines[2]), lines)
	var taken := meta.take_consumable("recipe", "fire_elixir")
	check("take consumes exact stock", taken.id == "fire_elixir"
		and meta.recipe_items.is_empty() and meta.recipe_stock.is_empty())
	check("take missing refuses empty", meta.take_consumable("recipe", "fire_elixir").is_empty())
	var legacy = Meta.new()
	var loaded: Array = legacy._load_items({}, "recipe_items", "id", {"herb_meal": 2})
	check("legacy counts migrate grey", loaded.size() == 2
		and loaded[0].rarity == "grey" and loaded[0].affixes.is_empty())
	var dirty := Recipes.clean_item({"id": "fire_elixir", "rarity": "green",
		"affixes": ["of_ruin", "bogus", "of_haste"]}, "id")
	check("clean caps affixes to rarity", dirty.affixes.size() == 1
		and dirty.affixes[0].id == "of_ruin")
	check("describe carries rarity affix effect",
		"Legendary of Ruin" in Recipes.describe("fire_elixir", false,
			{"rarity": "legendary", "affixes": affixes}))
	check("food describe carries rarity affix",
		"Legendary of Ruin" in Foods.describe("basic", false,
			{"rarity": "legendary", "affixes": affixes}))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

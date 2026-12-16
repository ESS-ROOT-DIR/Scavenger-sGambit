extends SceneTree
## Meal affix roll helper pins, positive controls included.
## Separate from test_scaffold.gd on purpose: schema owns that file.
## Run: godot --headless --fixed-fps 60 -s tests/test_meal_affix_roll.gd

const Affixes := preload("res://game/affixes.gd")
const Cooking := preload("res://game/fish_cooking.gd")
const Crops := preload("res://game/crop_progression.gd")
const MealRoll := preload("res://game/meal_affix_roll.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	_test_single_source()
	_test_fish_meals()
	_test_crop_meals()
	_test_stacking()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

## Pool and potency come from affixes.gd, never restated here.
func _test_single_source() -> void:
	var match_all := true
	for seed_value in range(0, 200):
		var meal: Dictionary = MealRoll.roll_for_fish_meal(seed_value,
			"catfish")
		var direct: Dictionary = Affixes.roll_seeded(seed_value, "fish",
			"catfish")
		if meal.affix_id != direct.affix_id \
				or meal.potency_pct != direct.potency_pct \
				or meal.label != direct.label:
			match_all = false
	check("fish meal roll is exactly the affixes roll for that seed",
		match_all)
	match_all = true
	for seed_value in range(0, 200):
		var meal: Dictionary = MealRoll.roll_for_crop_meal(seed_value,
			"shadow_cap", "rare")
		var direct: Dictionary = Affixes.roll_seeded(seed_value, "crop",
			"shadow_cap", "rare")
		if meal.affix_id != direct.affix_id \
				or meal.potency_pct != direct.potency_pct:
			match_all = false
	check("crop meal roll is exactly the affixes roll for that seed",
		match_all)
	check("seed derivation matches the existing cook site formula",
		MealRoll.derive_seed(3, 7) == 3 * 7919 + 7 * 104729)

func _test_fish_meals() -> void:
	var a: Dictionary = MealRoll.roll_for_fish_meal(
		MealRoll.derive_seed(2, 5), "eel")
	var b: Dictionary = MealRoll.roll_for_fish_meal(
		MealRoll.derive_seed(2, 5), "eel")
	check("positive control: same save state reproduces the meal affix",
		a.ok and a.meal_affix_label == b.meal_affix_label
		and a.kind == b.kind, a)
	var parsed: Dictionary = Affixes.parse_label(a.meal_affix_label)
	check("positive control: outcome label parses back through affixes",
		parsed.ok and parsed.affix_id == a.affix_id
		and parsed.potency_pct == a.potency_pct
		and parsed.kind == a.kind, parsed)
	check("koi meal never rolls, trophy rule",
		not MealRoll.roll_for_fish_meal(1, "ember_koi").ok
		and MealRoll.roll_for_fish_meal(1, "ember_koi").reason
			== "koi_never_cooks")
	check("unknown species has no meal roll",
		MealRoll.roll_for_fish_meal(1, "ghost").reason
			== "unknown_recipe")
	var common_gated := false
	var common_seen := {}
	for seed_value in range(0, 2000):
		var rolled: Dictionary = MealRoll.roll_for_fish_meal(seed_value,
			"minnow")
		common_seen[rolled.affix_id] = true
		if int(Affixes.AFFIXES[rolled.affix_id]["min_tier"]) > 0:
			common_gated = true
	check("positive control: common fish actually cannot reach gated affixes",
		not common_gated and common_seen.size() == 3, common_seen.keys())
	var rare_seen := {}
	for seed_value in range(0, 2000):
		rare_seen[MealRoll.roll_for_fish_meal(seed_value,
			"catfish").affix_id] = true
	check("positive control: rare fish actually reaches gated affixes",
		rare_seen.has("of_ash") and rare_seen.has("of_fortune")
		and rare_seen.size() == Affixes.ORDER.size(), rare_seen.keys())
	var cookable_roll := true
	for species in Cooking.RECIPES:
		if not MealRoll.roll_for_fish_meal(7, species).ok:
			cookable_roll = false
	check("every cooking recipe species rolls a meal affix", cookable_roll)

func _test_crop_meals() -> void:
	var a: Dictionary = MealRoll.roll_for_crop_meal(99, "ember_pepper",
		"epic")
	check("positive control: crop meal rolls with rarity tier applied",
		a.ok and a.tier == Crops.rarity_tier("epic")
		and Affixes.parse_label(a.meal_affix_label).ok, a)
	check("unknown crop rolls nothing",
		MealRoll.roll_for_crop_meal(1, "ghost_crop").reason
			== "unknown_crop")
	var common_gated := false
	for seed_value in range(0, 2000):
		var rolled: Dictionary = MealRoll.roll_for_crop_meal(seed_value,
			"herb", "common")
		if int(Affixes.AFFIXES[rolled.affix_id]["min_tier"]) > 0:
			common_gated = true
	check("common crop actually cannot reach gated affixes",
		not common_gated)
	var legendary_seen := {}
	for seed_value in range(0, 2000):
		legendary_seen[MealRoll.roll_for_crop_meal(seed_value,
			"shadow_cap", "legendary").affix_id] = true
	check("positive control: legendary crop reaches the whole pool",
		legendary_seen.size() == Affixes.ORDER.size(),
		legendary_seen.keys())
	var recipe_roll: Dictionary = MealRoll.roll_for_crop_recipe(42,
		"ember_stew", "rare")
	var direct: Dictionary = MealRoll.roll_for_crop_meal(42,
		"ember_pepper", "rare")
	check("crop recipe rolls off its primary ingredient",
		recipe_roll.ok and recipe_roll.recipe_id == "ember_stew"
		and recipe_roll.affix_id == direct.affix_id
		and recipe_roll.potency_pct == direct.potency_pct, recipe_roll)
	check("alchemy is not a meal and does not roll here",
		MealRoll.roll_for_crop_recipe(1, "battle_elixir").reason
			== "not_a_meal"
		and MealRoll.roll_for_crop_recipe(1, "ghost_recipe").reason
			== "unknown_recipe")
	var cooking_roll := true
	for recipe_id in Crops.RECIPES:
		var is_cooking := str(Crops.RECIPES[recipe_id]["station"]) \
			== "cooking"
		if MealRoll.roll_for_crop_recipe(7, recipe_id).ok != is_cooking:
			cooking_roll = false
	check("exactly the cooking recipes roll meal affixes", cooking_roll)

func _test_stacking() -> void:
	# Find a seed whose catfish roll is damage kind, then stack it
	# against a stored damage affix.
	var seed_value := -1
	var base: Dictionary = {}
	for s in range(0, 500):
		var rolled: Dictionary = MealRoll.roll_for_fish_meal(s, "catfish")
		if rolled.kind == "damage":
			seed_value = s
			base = rolled
			break
	check("positive control: found a damage meal roll to stack",
		seed_value >= 0, base)
	var stacked: Dictionary = MealRoll.roll_for_fish_meal(seed_value,
		"catfish", "of_embers +30%")
	var expected := Affixes.stack_potency(
		Affixes.parse_label("of_embers +30%"), base)
	check("same-kind meal affixes stack through the affixes cap",
		stacked.stacked and stacked.potency_pct == expected
		and stacked.potency_pct <= Affixes.STACK_CAP_PCT
		and Affixes.parse_label(stacked.meal_affix_label).potency_pct
			== expected, stacked)
	var replaced: Dictionary = MealRoll.roll_for_fish_meal(seed_value,
		"catfish", "of_the_furnace +20%")
	check("different kind replaces, one meal buff at a time",
		not replaced.stacked
		and replaced.replaced_label == "of_the_furnace +20%"
		and replaced.potency_pct == base.potency_pct, replaced)
	var fresh: Dictionary = MealRoll.roll_for_fish_meal(seed_value,
		"catfish", "garbage label")
	check("unreadable existing label leaves the fresh roll standing",
		fresh.ok and not fresh.stacked
		and fresh.meal_affix_label == base.meal_affix_label, fresh)

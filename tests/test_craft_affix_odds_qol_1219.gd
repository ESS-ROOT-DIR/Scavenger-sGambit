extends SceneTree
## Craft affix QoL: rarity odds disclosed where ingredients
## are spent, single-sourced from the roll table.
const FarmRecipes := preload("res://game/farm_recipes.gd")
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _init() -> void:
	var probe = FarmRecipes.new()
	check(probe.has_method("odds_text"), "odds text policy exists")
	if probe.has_method("odds_text"):
		var text := str(probe.call("odds_text"))
		check("55%" in text and "27%" in text
			and "13%" in text and "5%" in text,
			"odds text carries every rarity chance")
		check("Grey" in text and "Legendary" in text,
			"odds text names rarities")
	var total := 0
	for row in FarmRecipes.RARITY_ODDS:
		total += int(row[1])
	check(total == 100, "rarity odds sum to 100")
	# Roll behavior matches the table edges.
	var rng := RandomNumberGenerator.new()
	var seen := {}
	for i in 4000:
		seen[FarmRecipes.roll_rarity(rng)] = true
	check(seen.size() == 4, "all rarities roll")
	# Affix counts by rarity, grey positive control zero.
	check(FarmRecipes.roll_affixes("grey", rng).is_empty(),
		"grey rolls zero affixes")
	check(FarmRecipes.roll_affixes("legendary", rng).size() == 3,
		"legendary rolls three affixes")
	print("failures: ", failures)
	quit(1 if failures else 0)

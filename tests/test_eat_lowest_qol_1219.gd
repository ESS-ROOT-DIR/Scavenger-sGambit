extends SceneTree
## Eat lowest rarity saves the legendary for later.
const Meta := preload("res://game/meta.gd")
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _init() -> void:
	var meta = Meta.new()
	meta.food_items = [
		{"tier": "basic", "rarity": "grey", "affixes": []},
		{"tier": "basic", "rarity": "legendary", "affixes": []}]
	var taken: Dictionary = meta.call(
		"take_consumable", "food", "basic", true)
	check(str(taken.get("rarity", "")) == "grey",
		"eat lowest takes grey")
	check(meta.food_items.size() == 1
		and str(meta.food_items[0]["rarity"]) == "legendary",
		"legendary saved")
	# Positive control: plain eat still takes best.
	meta.food_items = [
		{"tier": "basic", "rarity": "grey", "affixes": []},
		{"tier": "basic", "rarity": "legendary", "affixes": []}]
	var best: Dictionary = meta.take_consumable("food", "basic")
	check(str(best.get("rarity", "")) == "legendary",
		"plain eat takes best")
	print("failures: ", failures)
	quit(1 if failures else 0)

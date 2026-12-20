extends SceneTree
const Loops := preload("res://game/match_loops.gd")
var failures := 0
func check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok:
		failures += 1
func _init() -> void:
	check("wood ladder wood ironwood heartwood",
		Loops.tier_item("tree", 1) == "wood"
		and Loops.tier_item("tree", 2) == "ironwood"
		and Loops.tier_item("tree", 3) == "heartwood")
	check("stone ladder stone iron mithril",
		Loops.tier_item("rock", 1) == "stone"
		and Loops.tier_item("iron", 2) == "iron_ore"
		and Loops.tier_item("iron", 3) == "mithril"
		and Loops.tier_item("rock", 3) == "mithril")
	check("herb and gold stay themselves",
		Loops.tier_item("herb", 3) == "herb"
		and Loops.tier_item("gold", 1) == "gold_ore")
	check("tier chance rises by act, none Act1",
		Loops.tier_chance(0) == 0.0
		and absf(Loops.tier_chance(3) - 0.12) < 0.0001
		and Loops.tier_chance(0) < Loops.tier_chance(1)
		and Loops.tier_chance(1) < Loops.tier_chance(2))
	check("positive control ironwood Act2 present",
		Loops.tier2_chance(0) == 0.0 and Loops.tier2_chance(1) == 0.02
		and Loops.tier3_chance(0) == 0.0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

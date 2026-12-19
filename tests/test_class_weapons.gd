extends SceneTree
const CW := preload("res://game/class_weapons.gd")
var failures := 0
func check(n: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + n)
	if not ok: failures += 1
func _init() -> void:
	check("9 classes 3 tiers", CW.LINES.size() == 9 and CW.LINES.values().all(func(v): return v.size() == 3))
	check("dagger classes only climber phantom", CW.LINES.climber[0] == "stone_dagger" and CW.LINES.phantom[0] == "stone_dagger" and CW.LINES.shield[0] == "wooden_sword")
	check("double daggers two hits", CW.HITS.mithril_double_daggers == 2)
	check("hide rates", CW.hide_chance("rat") == 0.40 and CW.hide_chance("rabbit") == 0.40 and CW.hide_chance("bat") == 0.10 and CW.hide_chance("beast") == 1.0)
	check("armor reduces", CW.reduced(100.0, 1) == 95.0 and CW.reduced(100.0, 4) == 65.0)
	var rng := RandomNumberGenerator.new(); rng.seed = 42
	var hides := 0
	for i in 10000: if rng.randf() < CW.hide_chance("beast"): hides += 1
	check("beast hide seeded sample", hides == 10000)
	check("armor two tiers each", CW.ARMOR_LINES.values().all(func(v): return v.size() == 2) and CW.ARMOR_LINES.shield[0] == "iron_armor" and CW.ARMOR_LINES.mage[0] == "cloth_armor")
	print("failures: ", failures)
	quit(1 if failures else 0)

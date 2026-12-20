extends SceneTree
const Loops := preload("res://game/match_loops.gd")
const ActSeeds := preload("res://game/act_seeds.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	check("gold act1 gated bands halved floor roll", Loops.gold_chance(0)==0.0 and Loops.gold_chance(1)==0.005 and Loops.gold_chance(2)==0.0075 and Loops.gold_chance(3)==0.01 and Loops.GOLD_FLOOR_CHANCE==0.0)
	check("act1 no iron ironwood tier", Loops.iron_chance(0)==0.0 and Loops.tier2_chance(0)==0.0 and Loops.tier3_chance(0)==0.0 and Loops.roll_tier(0,0.0)==1)
	check("act2 iron ironwood old 2pct no tier3", Loops.tier3_chance(1)==0.0 and Loops.tier2_chance(1)==0.02 and Loops.iron_chance(1)==0.02)
	check("act3 all rates up", Loops.iron_chance(2)>Loops.iron_chance(1) and Loops.rock_chance(2)>Loops.rock_chance(1) and Loops.herb_chance(2)>Loops.herb_chance(1) and Loops.tier2_chance(2)>Loops.tier2_chance(1) and Loops.tier3_chance(2)>Loops.tier3_chance(1))
	check("act4 all rates up", Loops.iron_chance(3)>Loops.iron_chance(2) and Loops.rock_chance(3)>Loops.rock_chance(2) and Loops.herb_chance(3)>Loops.herb_chance(2) and Loops.tier2_chance(3)>Loops.tier2_chance(2) and Loops.tier3_chance(3)>Loops.tier3_chance(2))
	check("grasses companions by biome", ActSeeds.seed_for_act(1)=="shadow_cap" and ActSeeds.seed_for_act(2)=="ember_pepper" and ActSeeds.seed_for_act(3)=="frost_mint")
	var rng := RandomNumberGenerator.new(); rng.seed = 4242
	var counts := [0,0,0,0]
	for act in 4:
		var tier3 := 0
		for i in 11000:
			if Loops.roll_tier(act, rng.randf()) == 3: tier3 += 1
		counts[act] = tier3
	print("seeded tier3 counts per 11000: ", counts)
	check("seeded tier3 counts rise from Act3", counts[0]==0 and counts[1]==0 and counts[2]>150 and counts[2]<300 and counts[3]>counts[2], counts)
	var src := FileAccess.get_file_as_string("res://game/main.gd")
	check("trees same height tier width only", src.contains("var s := 1.0 if kind == \"tree\"") and src.contains("node.scale = Vector3(w, 1.0, w)"))
	check("companion spawn next to grasses", src.contains("seed_for_act(act)") and src.contains("shadow_cap"))
	print("failures: ", failures)
	quit(1 if failures>0 else 0)

extends SceneTree
## Act biome pins: shipped mapping exact, rotation varies,
## endless continues. Run:
## godot --headless --fixed-fps 60 -s tests/test_act_biomes.gd

const ActBiomes := preload("res://game/act_biomes.gd")
const BiomeIdentity := preload("res://game/biome_identity.gd")
const RunConfig := preload("res://game/run_config.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	_test_shipped()
	_test_variation()
	_test_endless()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

func _test_shipped() -> void:
	# Biome bands cover acts 1-4; RunConfig row 4 is the
	# separate Nemesis Arena, checked below.
	for act in ActBiomes.ACT_COUNT:
		var info := ActBiomes.shipped_act(act)
		var src: Dictionary = RunConfig.ACTS[act]
		check("shipped act " + str(act),
			info["name"] == src["name"] and info["biome"] == src["biome"]
			and info["scaffold_biome"] == src["scaffold_biome"]
			and info["schedule"] == src["schedule"], info)
		check("shipped scaffold resolves " + str(act),
			BiomeIdentity.resolve(info["biome"]) == info["scaffold_biome"])
	var nemesis: Dictionary = RunConfig.ACTS[4]
	check("shipped act 4",
		nemesis["name"] == "Nemesis Arena"
		and nemesis["biome"] == "sanctum"
		and nemesis["scaffold_biome"] == "snow"
		and nemesis["schedule"] == [["eclipse", 270.0]], nemesis)
	check("shipped scaffold resolves 4",
		BiomeIdentity.resolve(nemesis["biome"])
			== nemesis["scaffold_biome"])
	check("shipped clamps past end like build_act",
		ActBiomes.shipped_act(9)["act"] == 3
		and ActBiomes.shipped_act(-2)["act"] == 0)
	check("shipped final is act 4 only",
		ActBiomes.shipped_act(3)["is_final"]
		and not ActBiomes.shipped_act(2)["is_final"])
	check("non-endless rotation is shipped order",
		ActBiomes.rotation(123, 4) == ["meadow", "ruin", "wastes", "sanctum"],
		ActBiomes.rotation(123, 4))
	check("act 1 never varies",
		ActBiomes.rotation(999, 1, true) == ["meadow"])

func _test_variation() -> void:
	# Positive control: seeded variation actually happens in
	# bands 2-4, primary still dominates, deterministic per seed.
	for act in [1, 2, 3]:
		var seen := {}
		var primary_hits := 0
		for seed_v in range(400):
			var biome := ActBiomes.biome_for(seed_v, act)
			seen[biome] = true
			if biome == ActBiomes.BANDS[act]["primary"]:
				primary_hits += 1
		check("band varies act " + str(act), seen.size() == 2, seen.keys())
		check("band primary dominates act " + str(act),
			primary_hits > 240 and primary_hits < 360, primary_hits)
	check("variation deterministic",
		ActBiomes.rotation(4242, 12, true) == ActBiomes.rotation(4242, 12, true))
	var rotations := {}
	for seed_v in range(60):
		rotations[str(ActBiomes.rotation(seed_v, 8, true))] = true
	check("rotations vary by seed", rotations.size() > 10, rotations.size())
	check("previous biome avoided",
		ActBiomes.biome_for(7, 1, "ruin") == "forest"
		and ActBiomes.biome_for(7, 1, "forest") == "ruin")

func _test_endless() -> void:
	# Positive control: endless actually continues past act 4,
	# cycles bands, escalates, never final, no back-to-back repeat.
	var seq := ActBiomes.rotation(2024, 16, true)
	check("endless rotation length", seq.size() == 16, seq)
	var repeat := false
	for i in range(1, seq.size()):
		repeat = repeat or seq[i] == seq[i - 1]
	check("endless no back-to-back repeat", not repeat, seq)
	var act4 := ActBiomes.act_info(2024, 4, true)
	var act8 := ActBiomes.act_info(2024, 8, true)
	check("endless act 5 is loop 1 band 0",
		act4["loop"] == 1 and act4["band"] == 0 and not act4["is_final"], act4)
	check("endless escalates per loop",
		act8["hp_mult"] > act4["hp_mult"] and act4["hp_mult"] > 1.0
		and act8["clock_mult"] < act4["clock_mult"]
		and act8["shard_bonus"] > act4["shard_bonus"], [act4, act8])
	check("endless schedule cycles band",
		act4["schedule"] == RunConfig.ACTS[0]["schedule"])
	check("endless far act resolves",
		ActBiomes.act_info(5, 100, true)["loop"] == 25)
	check("band and loop math",
		ActBiomes.band_of(7) == 3 and ActBiomes.loop_of(7) == 1
		and ActBiomes.band_of(8) == 0 and ActBiomes.loop_of(8) == 2)

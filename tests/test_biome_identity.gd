extends SceneTree
## Biome identity pins: copied values match their sources exactly,
## new act biomes offer their signature kinds, picks deterministic.
## Run: godot --headless --fixed-fps 60 -s tests/test_biome_identity.gd

const BiomeIdentity := preload("res://game/biome_identity.gd")
const MainScript := preload("res://game/main.gd")
const Platform := preload("res://addons/procgen/platform.gd")
const Heightmap := preload("res://addons/heightmap/heightmap.gd")
const RunConfig := preload("res://game/run_config.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	_test_consistency()
	_test_signature_positive_control()
	_test_pick_rules()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

func _test_consistency() -> void:
	# Tints: every biome, every key, exact colour vs main.gd.
	for biome in BiomeIdentity.TINTS:
		check("tint matches main " + biome,
			MainScript.BIOME_TINTS.has(biome)
			and MainScript.BIOME_TINTS[biome] == BiomeIdentity.TINTS[biome])
	check("exclude matches main",
		MainScript.STRUCTURE_EXCLUDE == BiomeIdentity.STRUCTURE_EXCLUDE)
	# Structure weights + platform rows vs platform.gd, shipped four.
	for biome in ["meadow", "forest", "desert", "snow"]:
		check("weights match platform " + biome,
			Platform.BIOMES[biome]["structures"] == BiomeIdentity.STRUCTURE_WEIGHTS[biome])
		var row: Dictionary = BiomeIdentity.PLATFORM[biome]
		check("platform row matches " + biome,
			Platform.BIOMES[biome]["ground"] == row["ground"]
			and Platform.BIOMES[biome]["stone_color"] == row["stone_color"]
			and Platform.BIOMES[biome]["surface"] == row["surface"]
			and Platform.BIOMES[biome]["foes"] == row["foes"])
		check("heightmap row matches " + biome,
			Heightmap.BIOMES[biome] == BiomeIdentity.HEIGHTMAP[biome])
	# Act mapping vs run_config: design biome + scaffold agree.
	# ACT_BIOMES is the distinct-biome list, not 1:1 with acts:
	# Nemesis Arena reuses sanctum, so index i runs off the end
	# (that script error silently skipped the checks below).
	for i in RunConfig.ACTS.size():
		var info: Dictionary = RunConfig.ACTS[i]
		check("act biome maps " + str(info["name"]),
			info["biome"] in BiomeIdentity.ACT_BIOMES
			and BiomeIdentity.resolve(info["biome"]) == info["scaffold_biome"],
			[BiomeIdentity.ACT_BIOMES, info])
	# New biomes are complete rows everywhere.
	for biome in ["ruin", "wastes", "sanctum"]:
		check("complete identity " + biome,
			BiomeIdentity.TINTS.has(biome)
			and BiomeIdentity.STRUCTURE_WEIGHTS.has(biome)
			and BiomeIdentity.PLATFORM.has(biome)
			and BiomeIdentity.HEIGHTMAP.has(biome)
			and BiomeIdentity.CHARACTER.has(biome)
			and BiomeIdentity.GROUND_KIND.has(biome)
			and BiomeIdentity.PATH_COLOR.has(biome))
	# Identity actually differs between act biomes.
	check("act canopies all differ",
		BiomeIdentity.tint("meadow")["canopy"] != BiomeIdentity.tint("ruin")["canopy"]
		and BiomeIdentity.tint("ruin")["canopy"] != BiomeIdentity.tint("wastes")["canopy"]
		and BiomeIdentity.tint("wastes")["canopy"] != BiomeIdentity.tint("sanctum")["canopy"])
	check("unknown biome falls back meadow",
		BiomeIdentity.resolve("nowhere") == "meadow"
		and BiomeIdentity.tint("nowhere") == BiomeIdentity.TINTS["meadow"])

func _test_signature_positive_control() -> void:
	# Positive control: signature kinds are actually offered and
	# actually picked across seeds, not just listed in a table.
	for biome in BiomeIdentity.SIGNATURE:
		var offered := {}
		for seed_v in range(300):
			for kind in BiomeIdentity.pick_sequence(seed_v, biome):
				offered[kind] = true
		for sig in BiomeIdentity.SIGNATURE[biome]:
			check("signature picked " + biome + " " + sig,
				offered.has(sig), offered.keys())
	# And signature is biome-specific: pyramid never in meadow,
	# observatory-heavy sanctum never grows a silo.
	var meadow_kinds := {}
	var sanctum_kinds := {}
	for seed_v in range(300):
		for kind in BiomeIdentity.pick_sequence(seed_v, "meadow"):
			meadow_kinds[kind] = true
		for kind in BiomeIdentity.pick_sequence(seed_v, "sanctum"):
			sanctum_kinds[kind] = true
	check("meadow never pyramid", not meadow_kinds.has("pyramid"))
	check("sanctum never silo or barn",
		not sanctum_kinds.has("silo") and not sanctum_kinds.has("barn"))

func _test_pick_rules() -> void:
	for biome in BiomeIdentity.ACT_BIOMES:
		var a := BiomeIdentity.pick_sequence(424242, biome)
		var b := BiomeIdentity.pick_sequence(424242, biome)
		check("deterministic sequence " + biome, a == b and a.size() == 6, a)
		var excluded := false
		var bigs := 0
		for kind in a:
			excluded = excluded or kind in BiomeIdentity.STRUCTURE_EXCLUDE
			if kind in BiomeIdentity.BIG_KINDS:
				bigs += 1
		check("no context kinds " + biome, not excluded, a)
		check("one big compound max " + biome, bigs <= 1, a)
	# Different seeds actually vary the ring (not a fixed list).
	var seqs := {}
	for seed_v in range(50):
		seqs[str(BiomeIdentity.pick_sequence(seed_v, "ruin"))] = true
	check("ruin sequences vary by seed", seqs.size() > 20, seqs.size())

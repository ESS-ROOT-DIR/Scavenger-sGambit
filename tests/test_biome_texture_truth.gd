extends SceneTree
## Biome texture assignment truth pins.
## Run: godot --headless --fixed-fps 60 -s tests/test_biome_texture_truth.gd

const Truth := preload("res://game/biome_texture_truth.gd")
const BiomeSurfaces := preload("res://game/biome_surfaces.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Each act/biome resolves its tabled set, design + scaffold.
	for act in 4:
		var resolved := Truth.resolve_act(act)
		for side in ["design", "scaffold"]:
			var r: Dictionary = resolved[side]
			check("act %d %s resolves" % [act, side], r["ok"], r)
			check("act %d %s ground tabled" % [act, side],
				r["ground"] == BiomeSurfaces.GROUND_KIND[r["biome"]])
			check("act %d %s kinds nonempty" % [act, side],
				r["kinds"].size() >= 4, r["kinds"])
	# All seven biomes resolve, sets actually differ.
	var sets := {}
	for biome in BiomeSurfaces.GROUND_KIND:
		var r := Truth.resolve(biome)
		check("biome resolves " + biome, r["ok"], r)
		sets[str(r["kinds"])] = biome
	check("biome sets vary", sets.size() >= 4, sets.keys())
	# Missing key fails loud, no silent fallback kinds.
	var bad := Truth.resolve("atlantis")
	check("unknown biome fails loud",
		not bad["ok"] and bad["missing"].size() == 5
		and bad["kinds"].is_empty(), bad)
	# Positive control: swapped biome row changes resolved set.
	var meadow := Truth.resolve_row("meadow",
		BiomeSurfaces.GROUND_KIND["meadow"],
		BiomeSurfaces.STRUCTURE_MIX["meadow"]["primary"],
		BiomeSurfaces.STRUCTURE_MIX["meadow"]["third"])
	var desert := Truth.resolve_row("meadow",
		BiomeSurfaces.GROUND_KIND["desert"],
		BiomeSurfaces.STRUCTURE_MIX["desert"]["primary"],
		BiomeSurfaces.STRUCTURE_MIX["desert"]["third"])
	check("swapped row changes set",
		meadow["kinds"] != desert["kinds"], [meadow, desert])
	check("swapped ground is desert sand", desert["ground"] == "sand")
	# Known mismatch stays named, not hidden: forest ground dirt
	# vs zone grass.
	var forest := Truth.resolve("forest")
	check("forest mismatch visible",
		forest["ground"] == "dirt" and forest["zone_ground"] == "grass",
		forest)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

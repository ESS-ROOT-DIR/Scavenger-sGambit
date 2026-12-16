extends SceneTree
## Biome texture resolver pre-wire pins: wiring pending in
## build_act, failure is for the right reason (resolver not
## referenced by main), direct-call positive control passes.
## Run: godot --headless --fixed-fps 60 -s tests/test_texture_resolver_wire.gd

const Truth := preload("res://game/biome_texture_truth.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var main_src := FileAccess.get_file_as_string("res://game/main.gd")
	# Pre-wire state, named plainly. When schema wires it, flip
	# this pin to contains and delete this comment block.
	var wired := main_src.contains("BiomeTextureTruth.resolve")
	print("resolver wired in main: ", wired)
	check("pre-wire failure reason is absence, not breakage",
		not wired or main_src.contains("push_error"))
	# Direct-call positive control: resolver itself works.
	for biome in ["meadow", "forest", "desert", "snow",
			"ruin", "wastes", "sanctum"]:
		check("direct resolve " + biome, Truth.resolve(biome)["ok"])
	# Insertion anchors exist in current main.
	check("build_act anchor", main_src.contains("func build_act"))
	check("biome assign anchor",
		main_src.contains("_biome = str(info[\"scaffold_biome\"])"))
	check("warm anchor", main_src.contains("Textures.warm_async"))
	check("ground material anchor",
		main_src.contains("func _ground_material"))
	# Forest mismatch visible, never papered over.
	var forest := Truth.resolve("forest")
	check("forest dirt vs grass visible",
		forest["ground"] == "dirt" and forest["zone_ground"] == "grass")
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

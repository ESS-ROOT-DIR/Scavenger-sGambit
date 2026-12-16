extends SceneTree
## Texture asset completeness truth: every resolved kind for all
## seven biomes exists and loads (procedural, no image files),
## missing kind fails loud naming biome+kind.
## Run: godot --headless --fixed-fps 60 -s tests/test_texture_completeness.gd

const Truth := preload("res://game/biome_texture_truth.gd")
const BiomeSurfaces := preload("res://game/biome_surfaces.gd")
const Textures := preload("res://addons/skins/textures.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

## Audit one biome's kinds. Returns missing "biome.kind" strings.
func audit(biome: String, kinds: Array) -> Array:
	var missing: Array = []
	for kind in kinds:
		if kind not in Textures.KINDS:
			missing.append(biome + "." + kind)
			continue
		var tex := Textures.texture(kind)
		if tex == null or tex.get_width() <= 0:
			missing.append(biome + "." + kind + " (unloadable)")
	return missing

func _init() -> void:
	Textures.set_quality("normal")
	var all_missing: Array = []
	var checked := 0
	for biome in BiomeSurfaces.GROUND_KIND:
		var resolved := Truth.resolve(biome)
		check("resolves " + biome, resolved["ok"], resolved)
		checked += resolved["kinds"].size()
		all_missing.append_array(audit(biome, resolved["kinds"]))
	check("kinds checked", checked >= 28, checked)
	check("zero missing assets", all_missing.is_empty(), all_missing)
	# Loadable means real pixels, distinct per kind (not the
	# ground fallback wearing another name).
	var ground_img := Textures.texture("ground").get_image()
	for kind in ["grass", "sand", "snow", "cobble"]:
		var img := Textures.texture(kind).get_image()
		check("pixels distinct " + kind,
			img.get_pixel(10, 10) != ground_img.get_pixel(10, 10)
			or img.get_pixel(40, 40) != ground_img.get_pixel(40, 40))
	# Positive controls: renamed/missing kinds caught, named.
	check("renamed kind caught",
		audit("meadow", ["grasss"]) == ["meadow.grasss"])
	check("missing kind caught named",
		audit("sanctum", ["obsidian"]) == ["sanctum.obsidian"])
	check("clean kind passes audit",
		audit("meadow", ["grass"]).is_empty())
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

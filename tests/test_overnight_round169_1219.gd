extends SceneTree
## Round one hundred sixty-nine (Micheal 2026-12-29):
## Scavenger alignment slice nine. quest shared files
## and README sync byte-identical, catalog-only
## dialogue/dialogue_box/quest/quest_log omitted with
## exact diverged-approved reason (Quests prestige
## locked, no dialogue surface). heightmap syncs
## byte-identical (pad buckets, async sample, lattice
## cache, junk path width); same seed heights exact,
## height_at_fast relocated game-side with its grid
## and invalidation preserved. character_creator is
## tweaked for the game (Vesta/Lilith ruled looks,
## horns, leg slider, accessory row, 44px swatches,
## phantom preview fix) so it stays diverged-approved
## exact; catalog hex junk guard ported in.
var Heightmap = load("res://addons/heightmap/heightmap.gd")
var Creator = load(
	"res://addons/character_creator/character_creator.gd")

var failures := 0
var passes := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)

func _text(path: String) -> String:
	return FileAccess.get_file_as_string(path)

func _init() -> void:
	# --- quest: shared in, catalog-only out ---
	check("quest interactable loads",
		load("res://addons/quest/interactable.gd") != null)
	check("quest interaction loads",
		load("res://addons/quest/interaction.gd") != null)
	var omitted := true
	for f in ["dialogue", "dialogue_box", "quest",
			"quest_log"]:
		if FileAccess.file_exists(
				"res://addons/quest/%s.gd" % f):
			omitted = false
	check("quest catalog-only omitted", omitted)
	check("quest README synced",
		FileAccess.get_md5("res://addons/quest/README.md")
			== "74a8c6394758d21a723dffecb4a5ec36")
	# --- heightmap: same seed exact ---
	var t = Heightmap.new(169, 120.0, "forest")
	t.add_pad(Vector2.ZERO, 6.0, 4.0, 0.0)
	t.add_pad(Vector2(30, -20), 5.0, 3.0, 1.5)
	t.add_path(Vector2(-40, 30), Vector2(40, -30), 1.9,
		Color(0.45, 0.36, 0.24))
	var acc := 0.0
	for iz in 25:
		for ix in 25:
			acc += t.height_at(-60.0 + ix * 5.0,
				-60.0 + iz * 5.0)
	check("heightmap seed169 heights exact",
		absf(acc - 217.457442139124) < 0.0001, acc)
	check("heightmap walkable seed169",
		t.has_walkable_path())
	check("heightmap pad flat center",
		absf(t.height_at(0.0, 0.0)) < 0.0001,
		t.height_at(0.0, 0.0))
	var det_ok := true
	for biome in ["meadow", "forest", "desert", "snow"]:
		var a = Heightmap.new(42, 60.0, biome)
		var b = Heightmap.new(42, 60.0, biome)
		a.add_pad(Vector2(10, 10), 5.0, 3.0, 2.0)
		b.add_pad(Vector2(10, 10), 5.0, 3.0, 2.0)
		if a.height_at(13.0, 7.0) != b.height_at(13.0, 7.0) \
				or not a.has_walkable_path():
			det_ok = false
	check("heightmap biomes deterministic walkable", det_ok)
	var junk = Heightmap.new(7, 60.0, "meadow")
	junk.add_path(Vector2.ZERO, Vector2(10, 0), 0.0,
		Color.RED)
	check("heightmap junk path width default",
		absf(float(junk._paths[0]["width"]) - 1.8) < 0.001,
		junk._paths[0]["width"])
	check("heightmap clear_paths exists",
		junk.has_method("clear_paths"))
	if junk.has_method("clear_paths"):
		junk.clear_paths()
	check("heightmap clear_paths empties",
		junk._paths.is_empty())
	check("heightmap async sample seam",
		junk.has_method("begin_sample_async")
		and junk.has_method("sample_grid")
		and junk.has_method("sample_ready"))
	var grid: PackedFloat32Array = junk.sample_grid() \
		if junk.has_method("sample_grid") \
		else PackedFloat32Array()
	check("heightmap sample_grid size",
		grid.size() == 61 * 61, grid.size())
	# height_at_fast relocated game-side, same law.
	var Fast = load("res://game/height_fast.gd")
	check("height_fast helper loads", Fast != null)
	if Fast != null:
		var c = Heightmap.new(9, 40.0, "meadow", 2.0)
		var before: float = Fast.height_at_fast(c, 0.0, 0.0)
		check("height_fast near exact",
			absf(before - c.height_at(0.0, 0.0)) < 0.25,
			[before, c.height_at(0.0, 0.0)])
		c.add_pad(Vector2.ZERO, 6.0, 2.0, before + 3.0)
		check("height_fast invalidates on pad",
			absf(Fast.height_at_fast(c, 0.0, 0.0)
				- (before + 3.0)) < 0.01,
			Fast.height_at_fast(c, 0.0, 0.0))
	# Chunked build body timing preserved.
	var host := Node3D.new()
	root.add_child(host)
	var bt = Heightmap.new(11, 40.0, "meadow", 2.0)
	bt.build_begin(host)
	check("heightmap build_body null stepping",
		bt.build_body() == null)
	while not bt.build_step(4):
		pass
	check("heightmap build_body lands",
		bt.build_body() != null
		and bt.build_body().get_parent() == host)
	# --- creator: ruled looks stay ---
	var vesta: Dictionary = Creator.preset_data("vesta")
	check("creator vesta white green gold",
		vesta["outfit"]["primary"] == "f8f5ec"
		and vesta["outfit"]["secondary"] == "2e7d4f"
		and vesta["outfit"]["trim"] == "e8b85c",
		vesta["outfit"])
	var lilith: Dictionary = Creator.preset_data("lilith")
	check("creator lilith red black cape",
		lilith["outfit"]["primary"] == "8a1220"
		and lilith["outfit"]["trim"] == "050507"
		and bool(lilith["outfit"]["cape"]),
		lilith["outfit"])
	var def: Dictionary = Creator.default_data()
	check("creator leg slider data",
		def["body"].has("leg")
		and Creator.PROP_RANGES.has("leg"))
	var lilith_body: Node3D = Creator.build(lilith)
	var vesta_body: Node3D = Creator.build(vesta)
	check("creator horns and skirt band kept",
		lilith_body.find_child("HornL", true, false) != null
		and vesta_body.find_child("SkirtBand", true, false)
			!= null)
	var panel_creator = Creator.install(root, {})
	var has_accessory := false
	var has_swatch44 := false
	var stack: Array = [panel_creator]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is Label and node.text == "Accessory":
			has_accessory = true
		if node is Button and node.custom_minimum_size \
				== Vector2(44, 44):
			has_swatch44 = true
		stack.append_array(node.get_children())
	check("creator accessory row kept", has_accessory)
	check("creator swatches 44 kept", has_swatch44)
	var kids_before: int = panel_creator.get_child_count()
	panel_creator.set_data(Creator.default_data())
	panel_creator.set_data(Creator.default_data())
	check("creator phantom fix kept",
		panel_creator.get_child_count() == kids_before,
		[kids_before, panel_creator.get_child_count()])
	# Catalog hex junk guard ported.
	var d: Dictionary = Creator.default_data()
	var was: String = d["outfit"]["primary"]
	var junk_ok: Variant = Creator.apply_outfit_color(
		d, "not-a-hex!")
	check("creator junk outfit hex refused",
		junk_ok == false
		and d["outfit"]["primary"] == was,
		[junk_ok, d["outfit"]["primary"]])
	var good_ok: Variant = Creator.apply_outfit_color(
		d, "#C94F2E")
	check("creator outfit hex whole outfit",
		good_ok == true
		and d["outfit"]["primary"] == "c94f2e"
		and d["outfit"]["secondary"] == "c94f2e"
		and d["outfit"]["trim"] == "c94f2e",
		[good_ok, d["outfit"]])
	var acc_ok: Variant = Creator.apply_accessory_color(
		d, "junk")
	check("creator junk accessory hex refused",
		acc_ok == false
		and d["outfit"]["trim"] == "c94f2e",
		[acc_ok, d["outfit"]["trim"]])
	# --- manifest and ratchet truth ---
	var manifest: Dictionary = JSON.parse_string(_text(
		"res://docs/COMPLIANCE_MANIFEST.json"))
	var addons: Dictionary = manifest["addons"]
	check("manifest quest approved",
		addons["quest"]["status"] == "diverged-approved"
		and str(addons["quest"]["reason"]).length() > 80,
		addons["quest"])
	check("manifest heightmap identical",
		addons["heightmap"]["status"] == "identical",
		addons["heightmap"])
	check("manifest creator approved",
		addons["character_creator"]["status"]
			== "diverged-approved"
		and str(addons["character_creator"]["reason"])
			.length() > 80,
		addons["character_creator"])
	var debt := _text("res://tests/compliance_debt.txt")
	var last := ""
	for line in debt.split("\n"):
		if line.strip_edges() != "" \
				and not line.strip_edges().begins_with("#"):
			last = line.strip_edges()
	check("ratchet 23", last == "23", last)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

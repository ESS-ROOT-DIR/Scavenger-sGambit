extends SceneTree
## Biome surface pins: shipped values match sources, kinds exist,
## modifiers behave. Run:
## godot --headless --fixed-fps 60 -s tests/test_biome_surfaces.gd

const BiomeSurfaces := preload("res://game/biome_surfaces.gd")
const BiomeIdentity := preload("res://game/biome_identity.gd")
const Platform := preload("res://addons/procgen/platform.gd")
const Textures := preload("res://addons/skins/textures.gd")
const FarmWeather := preload("res://game/farm_weather.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	_test_sources()
	_test_kinds_exist()
	_test_helpers()
	_test_modifiers()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

func _test_sources() -> void:
	# Structure mix mirrors platform _surface for shipped biomes:
	# hash 3 hits third, hash 4 hits primary, both directions.
	for biome in ["meadow", "forest", "desert", "snow"]:
		# Find real pieces hitting both mix branches and compare
		# against platform _surface directly.
		var saw_third := false
		var saw_primary := false
		for i in 60:
			var piece := {"biome": biome,
				"at": Vector3(float(i) * 1.37, 0, float(i) * 0.71),
				"angle": float(i) * 0.13}
			var h: int = Platform._piece_hash(piece)
			var mine: String = BiomeSurfaces.structure_kind(biome, h)
			if mine != Platform._surface(piece):
				saw_third = false
				saw_primary = false
				break
			if h % 3 == 0:
				saw_third = true
			else:
				saw_primary = true
		check("structure mix matches platform " + biome,
			saw_third and saw_primary)
		check("structure surface field " + biome,
			Platform.BIOMES[biome]["surface"] == BiomeSurfaces.STRUCTURE_SURFACE[biome])
		check("zone ground kind " + biome,
			Platform._ground_kind(biome) == BiomeSurfaces.zone_ground_kind(biome))
	# Direct mix table vs platform match arms, read 2026-12-15.
	check("mix forest plank/bark", BiomeSurfaces.STRUCTURE_MIX["forest"] == {"primary": "plank", "third": "bark"})
	check("mix desert brick/stone", BiomeSurfaces.STRUCTURE_MIX["desert"] == {"primary": "brick", "third": "stone"})
	check("mix snow block/stone", BiomeSurfaces.STRUCTURE_MIX["snow"] == {"primary": "block", "third": "stone"})
	check("mix meadow stone/cobble", BiomeSurfaces.STRUCTURE_MIX["meadow"] == {"primary": "stone", "third": "cobble"})
	# Ground kind agrees with biome_identity for every biome.
	for biome in BiomeSurfaces.GROUND_KIND:
		check("ground kind identity " + biome,
			BiomeSurfaces.ground_kind(biome) == BiomeIdentity.ground_kind(biome))
	# Flagged mismatches are real, pinned so they cannot silently
	# change meaning: forest ground dirt vs grass, meadow surface
	# field brick never returned by the mix.
	check("mismatch forest ground dirt vs grass",
		BiomeSurfaces.ground_kind("forest") == "dirt"
		and BiomeSurfaces.zone_ground_kind("forest") == "grass")
	check("mismatch meadow surface field dead",
		BiomeSurfaces.STRUCTURE_SURFACE["meadow"] == "brick"
		and BiomeSurfaces.structure_kind("meadow", 3) == "cobble"
		and BiomeSurfaces.structure_kind("meadow", 4) == "stone")

func _test_kinds_exist() -> void:
	# Positive control: every kind any biome requests is a real
	# texture kind, so warm lists never fall back to ground.
	for biome in ["meadow", "forest", "desert", "snow", "ruin", "wastes", "sanctum"]:
		var kinds := BiomeSurfaces.kinds_for(biome)
		var all_real := kinds.size() >= 5
		for kind in kinds:
			all_real = all_real and Textures.KINDS.has(kind)
		check("kinds real " + biome, all_real, kinds)
	# Identity kinds present: ruin cobble, sanctum snow+block,
	# wastes brick+sand, meadow grass+flower leaf.
	check("ruin requests cobble", BiomeSurfaces.kinds_for("ruin").has("cobble"))
	check("sanctum requests snow and block",
		BiomeSurfaces.kinds_for("sanctum").has("snow")
		and BiomeSurfaces.kinds_for("sanctum").has("block"))
	check("wastes requests brick and sand",
		BiomeSurfaces.kinds_for("wastes").has("brick")
		and BiomeSurfaces.kinds_for("wastes").has("sand"))
	check("desert no snow cap kind",
		not BiomeSurfaces.kinds_for("desert").has("snow"))

func _test_helpers() -> void:
	check("structure third on hash%3",
		BiomeSurfaces.structure_kind("ruin", 6) == "stone"
		and BiomeSurfaces.structure_kind("ruin", 7) == "cobble")
	check("structure unknown biome brick",
		BiomeSurfaces.structure_kind("nowhere", 7) == "brick")
	check("scatter meadow variants",
		BiomeSurfaces.scatter_entry("meadow", 0) == ["flower", "leaf"]
		and BiomeSurfaces.scatter_entry("meadow", 1) == ["ball", "cobble"]
		and BiomeSurfaces.scatter_entry("meadow", 2) == ["cone", "grass"])
	check("scatter snow variants",
		BiomeSurfaces.scatter_entry("snow", 0) == ["ball", "stone"]
		and BiomeSurfaces.scatter_entry("snow", 3) == ["ball", "snow"])
	check("scatter unknown falls meadow",
		BiomeSurfaces.scatter_entry("nowhere", 0) == ["flower", "leaf"])

func _test_modifiers() -> void:
	# Weather names match farm_weather exactly.
	for weather in FarmWeather.WEATHER_ORDER:
		check("weather mod exists " + weather,
			BiomeSurfaces.WEATHER_MOD.has(weather))
	# State resolution: rain wets meadow, snows sanctum, ashes wastes.
	check("rain wet meadow",
		BiomeSurfaces.surface_mod("meadow", "rain")["state"] == "wet")
	check("rain snow sanctum",
		BiomeSurfaces.surface_mod("sanctum", "rain")["state"] == "snow")
	check("rain ash wastes",
		BiomeSurfaces.surface_mod("wastes", "rain")["state"] == "ash")
	check("clear dry everywhere",
		BiomeSurfaces.surface_mod("wastes", "clear")["state"] == "dry"
		and BiomeSurfaces.surface_mod("sanctum", "clear")["state"] == "dry")
	# Positive control modifiers move numbers the right way:
	# wet lowers roughness and darkens, snow brightens, fog adds fog.
	var dry := BiomeSurfaces.surface_mod("meadow", "clear", "day")
	var wet := BiomeSurfaces.surface_mod("meadow", "rain", "day")
	check("wet slicker and darker",
		wet["roughness_mult"] < dry["roughness_mult"]
		and wet["darken"] < dry["darken"])
	check("snow brightens",
		BiomeSurfaces.surface_mod("snow", "storm", "day")["darken"] > 1.0)
	check("fog adds density",
		BiomeSurfaces.surface_mod("ruin", "fog", "day")["fog_add"] > 0.0)
	check("night dew slicker than day",
		BiomeSurfaces.surface_mod("meadow", "clear", "night")["roughness_mult"]
		< dry["roughness_mult"])
	check("unknown weather/phase neutral",
		BiomeSurfaces.surface_mod("meadow", "hail", "teatime")["state"] == "dry")

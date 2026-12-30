extends SceneTree
## Round178 alignment slice18, cooking_stations
## only: catalog synced byte-identical, shipped
## static API, titles, icons, numbers, recipe
## routing, and tiki yard visuals exact through
## game/cooking_stations_adapter.gd outside the
## synced files. Catalog junk guards land;
## farm call sites keep CookingStations names.
const Stations := preload(
	"res://game/cooking_stations_adapter.gd")
const Kit := preload(
	"res://addons/cooking_stations/cooking_stations.gd")
const Recipes := preload("res://game/farm_recipes.gd")
const Foods := preload("res://game/foods.gd")
const Layout := preload("res://game/farm_layout.gd")

var passes := 0
var failures := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)

func _near(a: float, b: float) -> bool:
	return absf(a - b) < 0.0001

func _init() -> void:
	check("order grill cauldron oven exact",
		Stations.ORDER == ["grill", "cauldron", "oven"],
		Stations.ORDER)
	check("titles exact",
		Stations.TITLES == {"grill": "Grill",
			"cauldron": "Tiki Cauldron",
			"oven": "Brick Oven"}, Stations.TITLES)
	check("icons exact",
		Stations.ICONS == {"grill": "🔥",
			"cauldron": "🗿", "oven": "🧱"},
		Stations.ICONS)
	check("range spread bow exact",
		_near(Stations.ACTION_RANGE, 2.8)
		and _near(Stations.SPREAD, 3.4)
		and _near(Stations.ARC_BOW, 0.8))
	check("flame colors exact",
		Stations.FLAME_CORE == Color(0.92, 0.12, 0.04)
		and Stations.FLAME_HEART
			== Color(1.0, 0.82, 0.28, 0.55)
		and Stations.FLAME_OUTER
			== Color(1.0, 0.42, 0.06, 0.62))
	var yard := Layout.tiki_at()
	var facing := (Layout.SPAWN_AT - yard).normalized()
	var spots := Stations.positions(yard, facing)
	var perp := Vector2(-facing.y, facing.x)
	check("positions arc exact",
		spots["cauldron"] == yard
		and spots["grill"].distance_to(
			yard + perp * 3.4 + facing * 0.8) < 0.0001
		and spots["oven"].distance_to(
			yard - perp * 3.4 + facing * 0.8) < 0.0001,
		spots)
	check("nearest finds each station",
		Stations.nearest(spots["grill"], spots) == "grill"
		and Stations.nearest(spots["cauldron"], spots)
			== "cauldron"
		and Stations.nearest(spots["oven"], spots) == "oven")
	check("nearest empty spawn forge and boundary",
		Stations.nearest(Layout.SPAWN_AT, spots) == ""
		and Stations.nearest(Layout.forge_at(), spots) == ""
		and Stations.nearest(Vector2(2.81, 0),
			{"grill": Vector2.ZERO}) == ""
		and Stations.nearest(Vector2(2.8, 0),
			{"grill": Vector2.ZERO}) == "grill")
	check("prompts exact",
		Stations.prompt_for("grill") == "🔥 Action: Grill"
		and Stations.prompt_for("cauldron")
			== "🗿 Action: Tiki Cauldron"
		and Stations.prompt_for("oven")
			== "🧱 Action: Brick Oven"
		and Stations.prompt_for("") == "")
	check("kind routing elixir cauldron else oven",
		Stations.station_for_kind("elixir") == "cauldron"
		and Stations.station_for_kind("food") == "oven"
		and Stations.station_for_kind("bread") == "oven"
		and Stations.station_for_kind("unknown") == "oven")
	var routed := true
	for id in Recipes.ORDER:
		if Recipes.station_of(id) not in Stations.ORDER:
			routed = false
	check("every farm recipe on a real station", routed)
	check("explicit grill recipes exact",
		Recipes.station_of("ember_stew") == "grill"
		and Recipes.station_of("fishing_meal") == "grill"
		and Recipes.station_of("pepper_skewer") == "grill")
	check("elixir and oven recipes exact",
		Recipes.station_of("storm_tea") == "cauldron"
		and Recipes.station_of("shadow_broth") == "cauldron"
		and Recipes.station_of("fire_elixir") == "cauldron"
		and Recipes.station_of("frost_ward") == "cauldron"
		and Recipes.station_of("golden_loaf") == "oven"
		and Recipes.station_of("herb_meal") == "oven")
	check("meal tiers bake in oven",
		Foods.station_of("basic") == "oven"
		and Foods.station_of("rare") == "oven"
		and Foods.station_of("legendary") == "oven")
	var host := Node3D.new()
	root.add_child(host)
	var refs := Stations.build(host, spots,
		atan2(facing.x, facing.y),
		func(_id: String, _spot: Vector2) -> float:
			return 1.25)
	check("build refs roots flames bubbles lights",
		refs["roots"].size() == 3
		and refs["flames"].size() == 35
		and refs["bubbles"].size() == 6
		and refs["lights"].size() == 7
		and refs["spots"] == spots,
		[refs["flames"].size(), refs["bubbles"].size(),
			refs["lights"].size()])
	var grill: Node3D = refs["roots"]["grill"]
	var cauldron: Node3D = refs["roots"]["cauldron"]
	var oven: Node3D = refs["roots"]["oven"]
	check("ground hook and root spots exact",
		_near(grill.position.y, 1.25)
		and _near(cauldron.position.y, 1.25)
		and _near(oven.position.y, 1.25)
		and Vector2(grill.position.x, grill.position.z)
			.distance_to(spots["grill"]) < 0.0001
		and Vector2(oven.position.x, oven.position.z)
			.distance_to(spots["oven"]) < 0.0001)
	check("grill parts and Chub name restored",
		grill.has_node("GrateBar0")
		and grill.has_node("Coals")
		and grill.has_node("GrillingChub")
		and not grill.has_node("GrillingFish")
		and grill.has_node("StationBody"))
	check("cauldron parts exact",
		cauldron.has_node("CauldronPot")
		and cauldron.has_node("BrewSurface")
		and cauldron.has_node("TikiPost/TikiFace")
		and cauldron.has_node("StationBody"))
	check("oven parts exact",
		oven.has_node("OvenDome")
		and oven.has_node("OvenMouth")
		and oven.has_node("OvenChimney")
		and oven.has_node("CoolingLoaf0")
		and oven.has_node("StationBody"))
	var hut: Node3D = refs["hut"]
	check("hut roof logs torches exact",
		hut.has_node("GrassRoof")
		and hut.has_node("GrassRoofSkirt")
		and hut.has_node("TikiPostBody")
		and hut.has_node("SittingLog")
		and hut.has_node("StumpSeat0")
		and hut.has_node("Torch0/TorchPole")
		and hut.has_node("Torch1/TorchWrap")
		and hut.has_node("Torch2")
		and hut.has_node("Torch3"))
	var oven_mat: StandardMaterial3D = \
		oven.get_node("OvenBase").material_override
	var roof_mat: StandardMaterial3D = \
		hut.get_node("GrassRoof").material_override
	var fish_mat: StandardMaterial3D = \
		grill.get_node("GrillingChub").material_override
	check("material hook keeps shipped textures",
		oven_mat.albedo_texture != null
		and roof_mat.albedo_texture != null
		and fish_mat.albedo_texture != null)
	var flame: MeshInstance3D = refs["flames"][0]["node"]
	var bubble: MeshInstance3D = refs["bubbles"][0]["node"]
	Stations.animate(refs, 0.0)
	var y0 := bubble.position.y
	Stations.animate(refs, 1.0)
	check("animate moves flames and bubbles",
		flame.scale != Vector3.ONE
		and absf(bubble.position.y - y0) > 0.001,
		[bubble.position.y, y0])
	var torch := Node3D.new()
	root.add_child(torch)
	var trefs := {"flames": [], "lights": []}
	Stations._flames(torch, Vector3.ZERO, 0.7, trefs)
	var names := {}
	var red_core := false
	for f in trefs["flames"]:
		var node: MeshInstance3D = f["node"]
		names[node.name] = true
		if node.name == "FlameCore":
			var m: StandardMaterial3D = \
				node.material_override
			red_core = m.emission.r > 0.85 \
				and m.emission.g < 0.25
	check("adapter flames five tongues red core light",
		trefs["flames"].size() == 5
		and trefs["lights"].size() == 1
		and names.has("FlameOuter")
		and names.has("FlameTongueL")
		and names.has("FlameTongueR")
		and names.has("FlameInner")
		and red_core, names.keys())
	# Catalog junk guards, direct kit instance.
	var kit = Kit.new()
	check("catalog kind and prompt normalize",
		kit.station_for_kind(" elixir ") == "cauldron"
		and kit.prompt_for(" grill ")
			== "🔥 Action: Grill")
	var zero_spots: Dictionary = kit.positions(yard,
		Vector2.ZERO)
	check("catalog zero facing falls back distinct",
		zero_spots["grill"] != zero_spots["cauldron"]
		and zero_spots["oven"] != zero_spots["cauldron"],
		zero_spots)
	kit.spread = true
	var bool_spots: Dictionary = kit.positions(yard, facing)
	check("catalog bool spread reads shipped",
		bool_spots["grill"].distance_to(
			spots["grill"]) < 0.0001, bool_spots)
	check("catalog junk nearest build animate inert",
		kit.nearest(Vector2.ZERO, "junk") == ""
		and kit.build(null, spots, 0.0,
			Callable()).is_empty())
	kit.animate("junk", "junk")
	kit.animate({"flames": ["junk"], "bubbles": [42],
		"lights": [null]}, true)
	check("catalog junk animate survived", true)
	check("plugin shell present",
		FileAccess.file_exists(
			"res://addons/cooking_stations/plugin.cfg")
		and FileAccess.file_exists(
			"res://addons/cooking_stations/plugin.gd")
		and "name=\"cooking_stations\"" in
			FileAccess.get_file_as_string(
				"res://addons/cooking_stations/plugin.cfg"))
	var farm_src := FileAccess.get_file_as_string(
		"res://game/farm.gd")
	check("farm uses adapter call sites unchanged",
		"res://game/cooking_stations_adapter.gd" in farm_src
		and "CookingStations.positions" in farm_src
		and "CookingStations.build" in farm_src
		and "CookingStations.nearest" in farm_src
		and "CookingStations.animate" in farm_src
		and "CookingStations.prompt_for" in farm_src
		and "CookingStations.ORDER" in farm_src
		and "CookingStations.ICONS" in farm_src
		and "CookingStations.TITLES" in farm_src)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

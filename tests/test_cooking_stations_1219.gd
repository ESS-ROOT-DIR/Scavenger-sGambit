extends SceneTree
## Tiki cooking yard (Micheal 2026-12-19): grill, tiki
## cauldron for elixirs, brick oven for meals under a
## grass-roof tiki hut way back, separate from the
## house, sitting logs and edge torches; recipes
## ungated by the forge/furnace.
const Stations := preload(
	"res://addons/cooking_stations/cooking_stations.gd")
const Foods := preload("res://game/foods.gd")
const Recipes := preload("res://game/farm_recipes.gd")
const Layout := preload("res://game/farm_layout.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var hut := Layout.hut_at()
	var yard := Layout.tiki_at()
	var facing := (Layout.SPAWN_AT - yard).normalized()
	var spots := Stations.positions(yard, facing)
	check("three stations in the yard",
		spots.size() == 3 and spots.has("grill")
		and spots.has("cauldron") and spots.has("oven"), spots)
	check("cauldron centered on the yard anchor",
		spots["cauldron"].distance_to(yard) < 0.01,
		spots["cauldron"])
	check("grill and oven flank under the roof",
		spots["grill"].distance_to(spots["cauldron"]) > 3.0
		and spots["oven"].distance_to(spots["cauldron"]) > 3.0
		and spots["grill"].x < yard.x
		and spots["oven"].x > yard.x, spots)
	# Nearest: positive at each station, negative far away
	# and at the forge (cooking is not the forge).
	check("nearest finds each station at its spot",
		Stations.nearest(spots["grill"], spots) == "grill"
		and Stations.nearest(spots["cauldron"], spots) == "cauldron"
		and Stations.nearest(spots["oven"], spots) == "oven")
	check("nearest empty at spawn and at the forge",
		Stations.nearest(Layout.SPAWN_AT, spots) == ""
		and Stations.nearest(Layout.forge_at(), spots) == "")
	# Layout (Micheal, corrected): house restored to its
	# original front-left spot, tiki yard separate way
	# back center, pond left, plots right.
	check("house restored original, forge front-right",
		hut == Vector2(-15, 12)
		and Layout.forge_at() == Vector2(15, 12), hut)
	check("tiki yard separate way back center",
		absf(yard.x) < 0.01 and yard.y < Layout.POND_AT.y
		and yard.distance_to(hut) > 20.0, yard)
	check("pond left, plots right of the centerpiece",
		Layout.POND_AT.x < spots["cauldron"].x
		and Layout.FIELD2_AT.x > spots["cauldron"].x
		and Layout.FIELD_AT.x > spots["cauldron"].x)
	check("prompt names the station",
		"Tiki Cauldron" in Stations.prompt_for("cauldron")
		and "Brick Oven" in Stations.prompt_for("oven")
		and Stations.prompt_for("") == "")
	# Recipe routing: elixirs cauldron, meals/bread oven,
	# every shipped recipe lands on a real station.
	check("elixirs route to the cauldron",
		Stations.station_for_kind("elixir") == "cauldron")
	check("meals and bread route to the oven",
		Stations.station_for_kind("food") == "oven"
		and Stations.station_for_kind("bread") == "oven")
	var routed := true
	for id in Recipes.ORDER:
		var st := Stations.station_for_kind(
			str(Recipes.recipe(id)["kind"]))
		if st not in Stations.ORDER or st == "grill":
			routed = false
	check("every recipe routes to cauldron or oven", routed)
	# Forge ungate: meal tiers craft with no furnace,
	# ingredient refusal still refuses.
	check("meal craft ungated by forge",
		Foods.can_craft("basic", 1, 0, 0, false)
		and Foods.can_craft("legendary", 3, 5, 10, false))
	check("ungated still needs ingredients",
		not Foods.can_craft("basic", 0, 9, 9, false)
		and not Foods.can_craft("legendary", 3, 5, 9, false)
		and not Foods.can_craft("nope", 9, 9, 9, false))
	# Built visuals: named parts per station, fire and
	# bubbles animate, colliders present.
	var host := Node3D.new()
	root.add_child(host)
	var refs := Stations.build(host, spots, atan2(facing.x, facing.y),
		func(_id: String, _spot: Vector2) -> float: return 0.0)
	var grill: Node3D = refs["roots"]["grill"]
	var cauldron: Node3D = refs["roots"]["cauldron"]
	var oven: Node3D = refs["roots"]["oven"]
	check("grill built with grate coals and Chub",
		grill.has_node("GrateBar0") and grill.has_node("Coals")
		and grill.has_node("GrillingChub")
		and grill.has_node("StationBody"))
	check("cauldron built with pot brew and tiki face",
		cauldron.has_node("CauldronPot")
		and cauldron.has_node("BrewSurface")
		and cauldron.has_node("TikiPost/TikiFace")
		and cauldron.has_node("StationBody"))
	check("oven built with dome mouth chimney loaves",
		oven.has_node("OvenDome") and oven.has_node("OvenMouth")
		and oven.has_node("OvenChimney")
		and oven.has_node("CoolingLoaf0")
		and oven.has_node("StationBody"))
	var tiki_hut: Node3D = refs["hut"]
	check("grass roof posts and sitting logs built",
		tiki_hut.has_node("GrassRoof")
		and tiki_hut.has_node("GrassRoofSkirt")
		and tiki_hut.has_node("TikiPostBody")
		and tiki_hut.has_node("SittingLog")
		and tiki_hut.has_node("StumpSeat0"))
	check("torches at the four yard edges",
		tiki_hut.has_node("Torch0/TorchPole")
		and tiki_hut.has_node("Torch1/TorchWrap")
		and tiki_hut.has_node("Torch2")
		and tiki_hut.has_node("Torch3")
		and absf(tiki_hut.get_node("Torch0").position.x) > 5.0
		and absf(tiki_hut.get_node("Torch3").position.z) > 3.0)
	check("fires bubbles and lights registered",
		refs["flames"].size() == 14 and refs["bubbles"].size() == 6
		and refs["lights"].size() == 7, refs["flames"].size())
	var flame: MeshInstance3D = refs["flames"][0]["node"]
	var bubble: MeshInstance3D = refs["bubbles"][0]["node"]
	Stations.animate(refs, 0.0)
	var y0 := bubble.position.y
	Stations.animate(refs, 1.0)
	check("animate moves flames and bubbles",
		flame.scale != Vector3.ONE
		and absf(bubble.position.y - y0) > 0.001,
		[bubble.position.y, y0])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

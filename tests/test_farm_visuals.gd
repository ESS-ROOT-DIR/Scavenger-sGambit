extends SceneTree
## Farm visuals pins: live crop art (plot_stage_visuals,
## sole owner since round fourteen) + weather dressing.
## Run: godot --headless --fixed-fps 60 -s tests/test_farm_visuals.gd

const FarmVisuals := preload("res://game/farm_visuals.gd")
const PlotStages := preload("res://game/plot_stage_visuals.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var kinds: Array = PlotStages.KIND_ART.keys()
	check("crop kinds ship six", kinds.size() == 6, kinds)
	check("crop kinds include herb and ember",
		"herb" in kinds and "ember_pepper" in kinds, kinds)
	var leaf_colors := {}
	for kind in kinds:
		leaf_colors[PlotStages.kind_art(kind)["leaf"].to_html()] = kind
	check("crop kinds distinct leaf colors",
		leaf_colors.size() == kinds.size(), leaf_colors.keys())
	check("unknown kind falls back to herb art",
		PlotStages.kind_art("nope") == PlotStages.kind_art("herb"))
	check("crop clock exactly 24 hours",
		PlotStages.HALF_GROW_SECONDS == 86400
		and PlotStages.normalized_grow_span(
			{"grow_span": 96 * 3600}) == 86400)
	check("sprinkler clock exactly 12 hours",
		PlotStages.normalized_grow_span(
			{"sprinkler_clock": true}) == 43200)
	check("stage empty is bare",
		PlotStages.stage_for({"state": "empty"}) == "empty")
	check("advance seeded water to watered",
		PlotStages.advance("seeded", "water") == "watered")
	check("advance watered tend to half",
		PlotStages.advance("watered", "tend") == "half")
	check("advance full harvest to empty",
		PlotStages.advance("full", "harvest") == "empty")
	var crop_host := Node3D.new()
	root.add_child(crop_host)
	var empty_refs := PlotStages.build(crop_host, "empty")
	var seeded_refs := PlotStages.build(crop_host, "seeded")
	var full_refs := PlotStages.build(crop_host, "full",
		Vector3.ZERO, "ember_pepper")
	check("full crop richer than empty bed",
		FarmVisuals.count_meshes(full_refs["root"])
		> FarmVisuals.count_meshes(empty_refs["root"]) + 5,
		[FarmVisuals.count_meshes(empty_refs["root"]),
			FarmVisuals.count_meshes(full_refs["root"])])
	check("seeded bed richer than empty bed",
		FarmVisuals.count_meshes(seeded_refs["root"])
		> FarmVisuals.count_meshes(empty_refs["root"]))
	var all_kinds_build := true
	var worst := 0
	for kind in kinds:
		var refs := PlotStages.build(crop_host, "full",
			Vector3.ZERO, kind)
		all_kinds_build = all_kinds_build \
			and refs["crop"] != null
		worst = maxi(worst,
			FarmVisuals.count_meshes(refs["root"]))
		refs["root"].free()
	check("every kind builds a full crop", all_kinds_build)
	PlotStages.animate(full_refs, 1.0)
	check("full crop bobs",
		absf((full_refs["crop"] as Node3D).position.y - 0.34)
		> 0.001, (full_refs["crop"] as Node3D).position.y)
	PlotStages.animate(empty_refs, 1.0)
	check("control: empty bed holds still",
		empty_refs["crop"] == null)
	# Measured worst kind (mint) 72 meshes with bed and
	# ready ring; morphology is Micheal's realistic crop
	# read, budget guards growth, not the art itself.
	check("full crop mesh budget", worst < 80, worst)
	check("full crop positive control", worst > 40, worst)
	check("16 full plots mesh budget", worst * 16 < 1280,
		worst * 16)
	crop_host.queue_free()

	# Weather dressing.
	var host := Node3D.new()
	root.add_child(host)
	var clear_day := FarmVisuals.weather_dressing(host, "clear", "day")
	check("clear day lanterns built but dark",
		clear_day["lanterns"].size() == 3
		and not clear_day["lanterns"][0]["light"].visible)
	check("clear day no ripples puddles shutters snow",
		clear_day["ripples"].is_empty() and clear_day["puddles"].is_empty()
		and clear_day["shutters"].is_empty() and clear_day["snow_caps"].is_empty())
	var clear_meshes := FarmVisuals.count_meshes(clear_day["root"])
	check("clear dressing positive control", clear_meshes > 5, clear_meshes)
	var rain := FarmVisuals.weather_dressing(host, "rain", "day")
	check("rain ripples and puddles",
		rain["ripples"].size() == 6 and rain["puddles"].size() == 6,
		[rain["ripples"].size(), rain["puddles"].size()])
	check("rain lanterns glow in day gloom",
		rain["lanterns"][0]["light"].visible)
	var storm := FarmVisuals.weather_dressing(host, "storm", "night")
	check("storm denser ripples than rain",
		storm["ripples"].size() > rain["ripples"].size())
	check("storm shutters closed",
		storm["shutters"].size() == 2
		and bool(storm["shutters"][0].get_meta("closed")))
	var fog := FarmVisuals.weather_dressing(host, "fog", "day")
	check("fog lanterns glow in day",
		fog["lanterns"][0]["light"].visible
		and FarmVisuals.lantern_strength("fog", "day")
		> FarmVisuals.lantern_strength("clear", "day"))
	check("fog halo bigger than clear night halo",
		(fog["lanterns"][0]["halo"] as Node3D).scale.x
		> (FarmVisuals.weather_dressing(host, "clear", "night")["lanterns"][0]["halo"] as Node3D).scale.x)
	var snow := FarmVisuals.weather_dressing(host, "clear", "day",
		{"season": "winter"})
	check("winter season snow roofs fence ice",
		snow["snow_caps"].size() == 7, snow["snow_caps"].size())
	var snow_weather := FarmVisuals.weather_dressing(host, "snow", "dusk")
	check("snow weather also dresses",
		snow_weather["snow_caps"].size() == 7)
	check("unknown weather falls back clear",
		FarmVisuals.weather_dressing(host, "hail", "day")["weather"] == "clear")
	FarmVisuals.animate_weather(storm, 1.25)
	check("storm ripple animates",
		(storm["ripples"][0] as Node3D).scale.x > 0.15)
	check("storm shutter rattles",
		absf((storm["shutters"][0] as Node3D).rotation.y
			- float(storm["shutters"][0].get_meta("base_yaw"))) > 0.001)
	FarmVisuals.animate_weather(clear_day, 1.0)
	check("control: clear weather animate stays calm",
		clear_day["ripples"].is_empty()
		and not clear_day["lanterns"][0]["light"].visible)
	var worst_weather := 0
	for w in FarmVisuals.WEATHERS:
		var d := FarmVisuals.weather_dressing(host, w, "night",
			{"season": "winter"})
		worst_weather = maxi(worst_weather, FarmVisuals.count_meshes(d["root"]))
	check("weather dressing mesh budget", worst_weather < 80, worst_weather)
	check("weather dressing positive control", worst_weather > 25,
		worst_weather)
	host.queue_free()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

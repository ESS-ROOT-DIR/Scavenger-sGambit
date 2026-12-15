extends SceneTree
## Farm visuals pins: crop variety palettes + seasonal tinting.
## Standalone until schema wires it into the scaffold suite.
## Run: godot --headless --fixed-fps 60 -s tests/test_farm_visuals.gd

const FarmVisuals := preload("res://game/farm_visuals.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var kinds: Array = FarmVisuals.crop_kinds()
	check("crop kinds ship six", kinds.size() == 6, kinds)
	check("crop kinds include herb and ember",
		"herb" in kinds and "ember_pepper" in kinds, kinds)
	# Every kind reads different at a glance: distinct leaf colors.
	var leaf_colors := {}
	for kind in kinds:
		var pal := FarmVisuals.crop_palette(kind)
		leaf_colors[pal["leaf"].to_html()] = kind
	check("crop kinds distinct leaf colors", leaf_colors.size() == kinds.size(),
		leaf_colors.keys())
	check("unknown kind falls back to herb",
		FarmVisuals.crop_palette("nope")["kind"] == "herb")
	check("unknown season tints nothing",
		FarmVisuals.crop_palette("herb", "monsoon")["leaf"]
		== FarmVisuals.crop_palette("herb")["leaf"])
	# Seasonal tint actually moves color, each season its own way.
	var summer: Color = FarmVisuals.crop_palette("herb", "summer")["leaf"]
	var autumn: Color = FarmVisuals.crop_palette("herb", "autumn")["leaf"]
	var winter: Color = FarmVisuals.crop_palette("herb", "winter")["leaf"]
	var spring: Color = FarmVisuals.crop_palette("herb", "spring")["leaf"]
	check("autumn leaf warmer than summer", autumn.r > summer.r,
		[autumn, summer])
	check("winter leaf paler than summer",
		winter.r > summer.r and winter.b > summer.b, [winter, summer])
	check("spring leaf brighter than summer", spring.g > summer.g,
		[spring, summer])
	check("favored season hint",
		FarmVisuals.favored_season("frost_mint", "winter")
		and not FarmVisuals.favored_season("frost_mint", "summer"))
	# Old signature still works, explicit colors win over tint.
	var plain := FarmVisuals.build_crop(4)
	check("build_crop old signature positive control",
		FarmVisuals.count_meshes(plain) > 10, FarmVisuals.count_meshes(plain))
	var override := FarmVisuals.build_crop(4,
		{"kind": "herb", "season": "winter", "leaf": Color(1, 0, 1)})
	var leaf_mat_ok := false
	for child in override.get_children():
		if child.name == "Canopy":
			var m := (child as MeshInstance3D).material_override as StandardMaterial3D
			leaf_mat_ok = m != null and m.albedo_color == Color(1, 0, 1)
	check("explicit leaf color wins over season tint", leaf_mat_ok)
	# Kind + season land in meta for the farm scene to read.
	var ember := FarmVisuals.build_crop_kind(4, "ember_pepper", "autumn")
	check("crop meta carries kind and season",
		ember.get_meta("kind") == "ember_pepper"
		and ember.get_meta("season") == "autumn")
	# Seasonal dressing adds meshes; summer is the plain baseline.
	var summer_crop := FarmVisuals.build_crop_kind(4, "herb", "summer")
	var winter_crop := FarmVisuals.build_crop_kind(4, "herb", "winter")
	var autumn_crop := FarmVisuals.build_crop_kind(4, "herb", "autumn")
	var spring_crop := FarmVisuals.build_crop_kind(4, "herb", "spring")
	check("winter dressing adds snow meshes",
		FarmVisuals.count_meshes(winter_crop)
		> FarmVisuals.count_meshes(summer_crop),
		[FarmVisuals.count_meshes(winter_crop),
			FarmVisuals.count_meshes(summer_crop)])
	check("autumn dressing adds fallen leaves",
		FarmVisuals.count_meshes(autumn_crop)
		> FarmVisuals.count_meshes(summer_crop))
	check("spring dressing adds blossom",
		FarmVisuals.count_meshes(spring_crop)
		> FarmVisuals.count_meshes(summer_crop))
	# Mesh budget with positive control: worst kind, ready, dressed.
	var worst := 0
	for kind in kinds:
		for season in FarmVisuals.SEASONS:
			var crop := FarmVisuals.build_crop_kind(4, kind, season)
			worst = maxi(worst, FarmVisuals.count_meshes(crop))
			crop.free()
	check("ready dressed crop mesh budget", worst < 30, worst)
	check("ready dressed crop positive control", worst > 15, worst)
	check("48 ready crops mesh budget", worst * 48 < 1400, worst * 48)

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
	var storm_crop := FarmVisuals.build_crop_kind(4, "herb", "summer")
	FarmVisuals.animate_crop_storm(storm_crop, 1.0, 0.0)
	check("storm crop leans", storm_crop.rotation.z > 0.08,
		storm_crop.rotation.z)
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

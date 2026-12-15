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
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

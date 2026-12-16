extends SceneTree
## World landmarks pins.
## Run: godot --headless --fixed-fps 60 -s tests/test_world_landmarks.gd

const WorldLandmarks := preload("res://game/world_landmarks.gd")
const BiomeIdentity := preload("res://game/biome_identity.gd")
const ActBiomes := preload("res://game/act_biomes.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Positive control: same seed identical, different seed moves.
	check("same seed identical rows",
		str(WorldLandmarks.landmarks(4242, 1))
		== str(WorldLandmarks.landmarks(4242, 1)))
	check("different seed moves landmarks",
		str(WorldLandmarks.landmarks(4242, 1))
		!= str(WorldLandmarks.landmarks(9999, 1)))
	check("different act moves landmarks",
		str(WorldLandmarks.landmarks(4242, 0))
		!= str(WorldLandmarks.landmarks(4242, 1)))
	for act in 4:
		var rows := WorldLandmarks.landmarks(777, act)
		check("act " + str(act) + " count", rows.size() == 3, rows.size())
		var biome: String = ActBiomes.shipped_act(act)["biome"]
		for row in rows:
			check("row biome act " + str(act), row["biome"] == biome)
			check("row kind in biome kinds",
				row["kind"] in WorldLandmarks.kinds_for(biome), row)
			check("row band", row["distance"] >= 27.5
				and row["distance"] <= 31.5, row["distance"])
			check("row clears spawn/portal",
				row["position"].length() >= 27.5 and row["position"].length() <= 32.0)
			check("row scale/icon/lore",
				row["scale"] >= 1.3 and row["scale"] <= 2.0
				and row["icon"] != "" and row["lore_key"].begins_with("landmark."))
		# Spacing actually enforced.
		for i in rows.size():
			for j in range(i + 1, rows.size()):
				check("spacing act " + str(act),
					rows[i]["position"].distance_to(rows[j]["position"])
					>= WorldLandmarks.MIN_SPACING)
	# Signature kinds single-sourced.
	for biome in BiomeIdentity.SIGNATURE:
		for kind in BiomeIdentity.SIGNATURE[biome]:
			check("signature kind " + biome + " " + kind,
				kind in WorldLandmarks.kinds_for(biome))
	check("unknown biome falls back meadow",
		WorldLandmarks.kinds_for("atlantis")
		== WorldLandmarks.kinds_for("meadow"))
	check("endless act resolves",
		WorldLandmarks.landmarks(5, 9, true).size() == 3)
	check("run landmarks four acts",
		WorldLandmarks.run_landmarks(5).size() == 4)
	var main_src := FileAccess.get_file_as_string("res://game/main.gd")
	check("live spawn ring 36 in main",
		main_src.contains("SPAWN_RING_RADIUS := 36.0"))
	check("live structure ring 24 in main",
		main_src.contains("Vector2(cos(angle), sin(angle)) * 24.0")
		or main_src.contains("* 24.0"))
	check("band inside spawn ring",
		WorldLandmarks.BAND_MAX < WorldLandmarks.SPAWN_RING - 4.0)
	check("band outside structure ring",
		WorldLandmarks.BAND_MIN > WorldLandmarks.STRUCTURE_RING)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

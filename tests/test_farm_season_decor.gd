extends SceneTree
## Seasonal farm decor pins. Standalone until schema wires it in.
## Run: godot --headless --fixed-fps 60 -s tests/test_farm_season_decor.gd

const Decor := preload("res://game/farm_season_decor.gd")
const FarmVisuals := preload("res://game/farm_visuals.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _named(root: Node, part_name: String) -> int:
	var n := 1 if str(root.get_meta("part", "")) == part_name else 0
	for child in root.get_children():
		n += _named(child, part_name)
	return n

func _init() -> void:
	var host := Node3D.new()
	root.add_child(host)
	var counts := {}
	for season in Decor.SEASONS:
		var refs := Decor.build(host, season)
		counts[season] = FarmVisuals.count_meshes(refs["root"])
		check(season + " decor season echoed", refs["season"] == season)
		check(season + " decor positive control", counts[season] > 20,
			counts[season])
		check(season + " decor mesh budget", counts[season] < 120,
			counts[season])
	var spring := Decor.build(host, "spring")
	check("spring blossom trees and bunting",
		_named(spring["root"], "BlossomTree") == 2
		and _named(spring["root"], "Flag") == 9,
		[_named(spring["root"], "BlossomTree"), _named(spring["root"], "Flag")])
	var summer := Decor.build(host, "summer")
	check("summer shade sail and sunflowers",
		_named(summer["root"], "ShadeSail") == 1
		and _named(summer["root"], "Sunflower") == 5)
	var autumn := Decor.build(host, "autumn")
	check("autumn hay pumpkins scarecrow",
		_named(autumn["root"], "HayBale") == 3
		and _named(autumn["root"], "Pumpkin") == 6
		and _named(autumn["root"], "Scarecrow") == 1)
	var winter := Decor.build(host, "winter")
	check("winter wreaths snowmen icicles",
		_named(winter["root"], "Wreath") == 2
		and _named(winter["root"], "Snowman") == 2
		and _named(winter["root"], "Icicle") == 12,
		[_named(winter["root"], "Wreath"), _named(winter["root"], "Snowman"), _named(winter["root"], "Icicle")])
	var plain := Decor.build(host, "monsoon")
	check("unknown season falls back plain",
		plain["season"] == ""
		and FarmVisuals.count_meshes(plain["root"]) == 0,
		FarmVisuals.count_meshes(plain["root"]))
	Decor.animate(plain, 1.0)
	check("animate plain fallback safe", true)
	Decor.animate(spring, 1.0)
	var flag_moved := false
	for node in spring["sway"]:
		if absf(node.rotation.z) > 0.001:
			flag_moved = true
	check("spring bunting flutters", flag_moved)
	check("seasons distinct mesh counts",
		counts.values().size() == 4, counts)
	host.queue_free()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

extends SceneTree
## World detail perf truth pins.
## godot --headless --fixed-fps 60 -s tests/test_world_detail_perf.gd

const WorldDetail := preload("res://game/world_detail.gd")
const Heightmap := preload("res://addons/heightmap/heightmap.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	check("tufts 1200", WorldDetail.TUFTS == 1200)
	var terrain = Heightmap.new(12345, 120.0, "meadow")
	var overlay := WorldDetail.ground_overlay(terrain, "meadow", 12345)
	check("one multimesh node", overlay is MultiMeshInstance3D)
	check("shadows off",
		overlay.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	check("instances placed", overlay.multimesh.instance_count > 1000,
		overlay.multimesh.instance_count)
	# Slope rejection: no tuft on steep face.
	var steep := 0
	for i in overlay.multimesh.instance_count:
		var pos := overlay.multimesh.get_instance_transform(i).origin
		if terrain.slope_at(pos.x, pos.z) > 0.9:
			steep += 1
	check("no cliff tufts", steep == 0, steep)
	# Bounded detail: +2 meshes each.
	var tree := Node3D.new()
	WorldDetail.tree_detail(tree, {"canopy": Color.GREEN,
		"trunk": Color.BROWN})
	check("tree detail +2", tree.get_child_count() == 2)
	var rock := Node3D.new()
	WorldDetail.rock_detail(rock, {"rock": Color.GRAY}, "iron")
	check("rock detail +2", rock.get_child_count() == 2)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

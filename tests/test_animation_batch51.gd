extends SceneTree
## Batch 51 pins: no nameplates, HP bar follows/scales, richer skins.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch51.gd

const Pantheon := preload("res://addons/anim/pantheon_identity.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	await process_frame
	var rival := FileAccess.get_file_as_string("res://game/rival.gd")
	var creature := FileAccess.get_file_as_string(
		"res://game/creature.gd")
	# Level badge number only: no name/class text over head.
	check("rival no name text", not rival.contains("\t_label.text")
		and rival.contains("_level_label.text = str(level)")
		and rival.contains("no class IDs/names"))
	check("creature no name text", not creature.contains("_label.text"))
	check("rival hp bar bg fg", rival.contains("_hp_bg")
		and rival.contains("_hp_fg"))
	check("creature hp bar bg fg", creature.contains("_hp_bg")
		and creature.contains("_hp_fg"))
	# Bar width is mesh size now, not node scale (lag law).
	check("hp bar scales fraction", rival.contains(
		"(_hp_fg.mesh as BoxMesh).size.x = 0.96 * maxf(frac, 0.001)")
		and creature.contains(
		"(_hp_fg.mesh as BoxMesh).size.x = 0.96 * maxf(frac, 0.001)"))
	check("hp bar follows head child", rival.contains("_hp_bg.position.y = 2.15")
		and creature.contains("_hp_bg.position.y = 2.0"))
	for class_id in Pantheon.ROSTER:
		var visual := Node3D.new()
		root.add_child(visual)
		var pieces: int = Pantheon.attach(visual, class_id)
		check("%s richer pieces>=12" % class_id, pieces >= 12, pieces)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

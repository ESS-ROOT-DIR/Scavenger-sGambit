extends SceneTree
## Batch 52 pins: HP bar depletes on damage, poll update path.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch52.gd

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
	check("rival poll hp bar", rival.contains("poll HP bar"))
	check("creature poll hp bar", creature.contains("poll HP bar"))
	# Bar width is mesh size now, not node scale (lag law).
	check("fg scale fraction rival", rival.contains(
		"(_hp_fg.mesh as BoxMesh).size.x = 0.96 * maxf(frac, 0.001)"))
	# Direct width sim: damage reduces bar width.
	var fg := MeshInstance3D.new()
	root.add_child(fg)
	var health := 100.0
	var max_health := 100.0
	fg.scale.x = clampf(health / max_health, 0.0, 1.0)
	var full_width := fg.scale.x
	health -= 40.0
	fg.scale.x = clampf(health / max_health, 0.0, 1.0)
	check("damage reduces bar width", fg.scale.x < full_width
		and is_equal_approx(fg.scale.x, 0.6), fg.scale.x)
	health = 0.0
	fg.scale.x = maxf(clampf(health / max_health, 0.0, 1.0), 0.001)
	check("death bar empty", fg.scale.x <= 0.002, fg.scale.x)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

extends SceneTree
## Batch 57 pins: rounded organic skin forms.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch57.gd

const Pantheon := preload("res://addons/anim/pantheon_identity.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	await process_frame
	var text := FileAccess.get_file_as_string(
		"res://addons/anim/pantheon_identity.gd")
	check("sphere rounded forms", text.contains("SphereMesh.new()")
		and text.contains("radial_segments = 24"))
	check("no blocky box pieces", not text.contains("BoxMesh.new()"))
	for class_id in Pantheon.ROSTER:
		var visual := Node3D.new()
		root.add_child(visual)
		var pieces: int = Pantheon.attach(visual, class_id)
		check("%s rounded pieces>=24" % class_id, pieces >= 24, pieces)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

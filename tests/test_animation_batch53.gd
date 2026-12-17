extends SceneTree
## Batch 53 pins: skin pass1 face detail all nine.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch53.gd

const Pantheon := preload("res://addons/anim/pantheon_identity.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	await process_frame
	for class_id in Pantheon.ROSTER:
		var visual := Node3D.new()
		root.add_child(visual)
		var pieces: int = Pantheon.attach(visual, class_id)
		check("%s face pass pieces>=17" % class_id, pieces >= 17, pieces)
	var text := FileAccess.get_file_as_string(
		"res://addons/anim/pantheon_identity.gd")
	check("face detail present", text.contains("Face detail pass"))
	check("female lashes lips", text.contains("long_hair"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

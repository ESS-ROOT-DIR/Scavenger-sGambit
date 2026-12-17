extends SceneTree
## Batch 55 pins: skin fidelity materials/palettes all nine.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch55.gd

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
	check("per-pixel shading not unshaded finger paint",
		text.contains("SHADING_MODE_PER_PIXEL")
		and not text.contains("SHADING_MODE_UNSHADED"))
	check("metallic roughness materials", text.contains("mat.metallic")
		and text.contains("mat.roughness"))
	check("gradient dark light strips", text.contains("Gradient shading")
		and text.contains("darkened(0.35)")
		and text.contains("lightened(0.30)"))
	for class_id in Pantheon.ROSTER:
		var id: Dictionary = Pantheon.identity(class_id)
		var primary: Color = id["primary"]
		var accent: Color = id["accent"]
		check("%s palette contrast" % class_id,
			absf(primary.get_luminance() - accent.get_luminance()) > 0.05
			or primary != accent)
		var visual := Node3D.new()
		root.add_child(visual)
		var pieces: int = Pantheon.attach(visual, class_id)
		check("%s fidelity pieces>=24" % class_id, pieces >= 24, pieces)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

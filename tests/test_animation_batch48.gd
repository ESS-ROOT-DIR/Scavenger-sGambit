extends SceneTree
## Batch 48 pins: bubble fit per silhouette, weakest skins upgraded.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch48.gd

const ShieldBubble := preload("res://addons/anim/shield_bubble.gd")
const Pantheon := preload("res://addons/anim/pantheon_identity.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	await process_frame
	var bubble: Node = ShieldBubble.new()
	root.add_child(bubble)
	check("merlin bubble fits hat tall",
		bubble.fit_for("mage") == Vector3(1.05, 1.45, 1.05),
		bubble.fit_for("mage"))
	check("atlas bubble crown fit",
		bubble.fit_for("shield").y >= 1.29)
	check("lilith bubble wings wide",
		bubble.fit_for("phantom").x >= 1.54)
	check("default bubble control",
		bubble.fit_for("archer") == Vector3.ONE)
	for class_id in ["climber", "bomber", "starfall"]:
		var visual := Node3D.new()
		root.add_child(visual)
		var pieces: int = Pantheon.attach(visual, class_id)
		check("%s weakest upgraded pieces>=10" % class_id,
			pieces >= 10, pieces)
	check("lineup composite exists", FileAccess.file_exists(
		"res://docs/pantheon_lineup.png"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

extends SceneTree
## Batch 41 pins: bubble class tints exact per class.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch41.gd

const ShieldBubble := preload("res://addons/anim/shield_bubble.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	await process_frame
	var bubble: Node = ShieldBubble.new()
	root.add_child(bubble)
	check("mage arcane violet exact",
		bubble.tint_for("mage") == Color(0.62, 0.30, 1.0),
		bubble.tint_for("mage"))
	check("shield gold amber exact",
		bubble.tint_for("shield") == Color(1.0, 0.72, 0.20),
		bubble.tint_for("shield"))
	check("default blue control",
		bubble.tint_for("archer") == Color(0.45, 0.75, 1.0))
	check("mage shield distinct at glance",
		bubble.tint_for("mage") != bubble.tint_for("shield"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

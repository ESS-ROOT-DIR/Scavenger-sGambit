extends SceneTree
## Animation batch 12 pins: Bulwark shield bubble visual.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch12.gd

const ShieldBubble := preload("res://addons/anim/shield_bubble.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

class FakeHealth:
	extends Node
	var shield := 0.0
	var shield_max := 0.0

func _init() -> void:
	var body := Node3D.new()
	root.add_child(body)
	var health := FakeHealth.new()
	body.add_child(health)
	var bubble: Node = ShieldBubble.new()
	body.add_child(bubble)
	await process_frame

	bubble.tick(0.016)
	check("invisible with no shield", not bubble.bubble_visible())
	health.shield_max = 30.0
	health.shield = 30.0
	bubble.tick(0.016)
	check("visible at full shield", bubble.bubble_visible()
		and bubble.shield_fraction() == 1.0)
	var full_alpha: float = bubble.bubble_alpha()
	health.shield = 15.0
	bubble.tick(0.016)
	check("soak pulses", bubble.stats["pulses"] >= 1, bubble.stats)
	check("alpha tracks fraction plus pulse", bubble.bubble_alpha() > 0.0)
	for i in 30:
		bubble.tick(0.016)
	check("half shield dimmer than full", bubble.bubble_alpha() < full_alpha,
		[full_alpha, bubble.bubble_alpha()])
	health.shield = 0.0
	bubble.tick(0.016)
	check("break flashes", bubble.stats["breaks"] == 1
		and bubble.bubble_visible(), bubble.stats)
	for i in 60:
		bubble.tick(0.016)
	check("gone after break flash", not bubble.bubble_visible())
	health.shield = 10.0
	bubble.tick(0.016)
	check("refill counted and visible", bubble.stats["refills"] >= 1
		and bubble.bubble_visible(), bubble.stats)

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

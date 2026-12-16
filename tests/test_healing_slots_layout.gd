extends SceneTree
## Healing slots regression: third over Dash, GCD sweep.
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _init() -> void:
	var hotbar = load("res://addons/ui/hotbar.gd").new()
	root.add_child(hotbar)
	await process_frame
	await process_frame
	var vp: Vector2 = hotbar.get_viewport_rect().size
	var k: float = 1.0 if vp.x > vp.y else 1.0 / 1.4
	check(hotbar._touch_buttons.size() == 3, "three consumable slots")
	var centers: Array = []
	for b in hotbar._touch_buttons:
		centers.append(b.position + b.size * 0.5)
	# Dash center offset (-370,-110) scaled touch f: at
	# landscape k=1 dash x = vp.x-370*f_touch; hotbar uses
	# its own k, compare relative offsets instead.
	var third: Vector2 = centers[2]
	check(absf((third.x - vp.x) - (-370.0 * k)) < 8.0,
		"third slot over Dash x offset %.0f" % (third.x - vp.x))
	check(third.y < vp.y - 110.0 * k, "slots above Dash")
	check(centers[0].x < centers[1].x and centers[1].x < centers[2].x,
		"other two left of third")
	# GCD green sweep present on all three.
	for i in 3:
		var sweep = hotbar._touch_buttons[i].get_node_or_null("GcdSweep")
		check(sweep != null and sweep.color.g > 0.9,
			"slot %d green GCD sweep present" % (i + 1))
	hotbar.start_gcd()
	hotbar._update_gcd_sweep()
	check(hotbar._touch_buttons[0].get_node("GcdSweep").visible,
		"GCD sweep visible during cooldown")
	# Wrong-position positive control: centered row fails.
	var centered_x := vp.x - 370.0 * k
	check(absf(centers[1].x - centered_x) > 10.0,
		"positive control centered-row position fails")
	print("failures: ", failures)
	quit(1 if failures else 0)

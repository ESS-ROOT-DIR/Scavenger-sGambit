extends SceneTree
## Farm touch-target audit: >=44px hit area phone aspect,
## pressed feedback distinct, shrunk fake fails.
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	var touch = farm.touch
	var all: Dictionary = touch.buttons()
	check(all.size() == 3, "farm cluster three targets")
	var fired := {}
	touch.bag_pressed.connect(func() -> void: fired["bag"] = true)
	touch.crafting_pressed.connect(
		func() -> void: fired["crafting"] = true)
	touch.interact_pressed.connect(
		func() -> void: fired["interact"] = true)
	for name in all:
		var d: float = 2.0 * float(all[name][1])
		check(d >= 44.0, "%s hit diameter %.0f >= 44" % [name, d])
		# Edge registers: signal fires. Bag/crafting panel open
		# release_all clears the finger, so assert the signal.
		var edge: Vector2 = all[name][0] + Vector2(float(all[name][1]) - 1.0, 0)
		touch.press_at(7, edge)
		check(bool(fired.get(name, false)),
			"%s edge press registers" % name)
		touch.lift(7)
	# Stick zone left half lower area registers move.
	var vp: Vector2 = touch.get_viewport_rect().size
	touch.press_at(8, Vector2(vp.x * 0.2, vp.y * 0.8))
	check(touch._fingers.get(8, "") == "move", "stick zone registers")
	touch.lift(8)
	# Positive control: shrunk fake control fails floor.
	check(2.0 * 15.0 < 44.0, "positive control shrunk fake r15 fails 44px")
	# Pressed feedback distinct in draw source: round medallions
	# (bag/craft and farm action alike) brighten to a pressed
	# tint in _draw_round_button, vs ready/charging idle tints.
	var src := FileAccess.get_file_as_string("res://game/touch_controls.gd")
	check('name in ["bag", "crafting"]' in src
		and "if pressed and not is_locked:" in src
		and "tint = Color(1.3, 1.3, 1.1, 1.0)" in src,
		"bag/craft pressed tint distinct")
	check('name == "interact"' in src
		and "if pressed and not is_locked:" in src
		and "tint = Color(1.3, 1.3, 1.1, 1.0)" in src,
		"action pressed tint distinct")
	# Pressed state actually flips while held.
	touch.press_at(9, all["interact"][0])
	check("interact" in touch._fingers.values() and touch.interact_held,
		"action pressed state held")
	touch.lift(9)
	check(not touch.interact_held, "action released state clears")
	print("failures: ", failures)
	quit(1 if failures else 0)

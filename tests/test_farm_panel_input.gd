extends SceneTree
## Farm panel-open input truth: opening Bag/Craft/Shop
## while holding stick/Action leaves no stuck state.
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
	var vp: Vector2 = touch.get_viewport_rect().size
	var origin := Vector2(vp.x * 0.2, vp.y * 0.8)
	for mode in ["bag", "craft", "shop"]:
		# Hold stick deflected + Action held.
		touch.press_at(3, origin)
		touch.drag_at(3, origin + Vector2(80, 0), Vector2.ZERO)
		touch.press_at(4, touch.buttons()["interact"][0])
		check(touch.stick != Vector2.ZERO and touch.interact_held,
			"%s precondition stick+action held" % mode)
		farm._show_bag(mode)
		await process_frame
		check(touch.stick == Vector2.ZERO,
			"%s open clears stuck stick" % mode)
		check(not touch.interact_held,
			"%s open clears stuck action" % mode)
		farm._show_bag(mode)
		await process_frame
		check(touch.stick == Vector2.ZERO and not touch.interact_held,
			"%s close no repeat interact" % mode)
		touch.release_all()
	# Positive control: stuck state is detectable.
	touch.stick = Vector2(0.8, 0)
	touch.interact_held = true
	check(touch.stick != Vector2.ZERO and touch.interact_held,
		"positive control stuck state caught")
	touch.release_all()
	print("failures: ", failures)
	quit(1 if failures else 0)

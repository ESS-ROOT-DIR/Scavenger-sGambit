extends SceneTree
## release_all truth. Headless state only.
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
	touch.press_at(4, Vector2(vp.x * 0.2, vp.y * 0.8))
	touch.drag_at(4, Vector2(vp.x * 0.2 + 80, vp.y * 0.8), Vector2.ZERO)
	touch.press_at(3, touch.buttons()["interact"][0])
	check(touch.stick != Vector2.ZERO and touch.interact_held,
		"positive control held stick and button")
	touch.release_all()
	check(touch.stick == Vector2.ZERO, "release_all zeroes stick")
	check(not touch.interact_held and not touch.attack_held,
		"release_all drops held buttons")
	check(touch._fingers.is_empty(), "release_all clears fingers")
	# Keyboard/pad held state is InputMap, not touch state.
	check(not Input.is_action_pressed("move_forward"),
		"no stuck keyboard action headless")
	print("failures: ", failures)
	quit(1 if failures else 0)

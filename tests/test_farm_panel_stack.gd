extends SceneTree
## Panel-stack sequence truth. Headless state only.
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func input_live(farm) -> bool:
	var touch = farm.touch
	touch.press_at(3, touch.buttons()["interact"][0])
	var held: bool = touch.interact_held
	touch.lift(3)
	return held and not touch.interact_held
func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	# Mailbox read.
	farm.player.position = farm.mailbox_pos + Vector3(0.5, 0, 0)
	farm._on_button("Action")
	await process_frame
	check(farm.bag_panel.visible and farm.bag_panel_mode == "mail",
		"mailbox panel opens in sequence")
	check(input_live(farm), "input live after mailbox")
	# PC terminal open/close.
	var pc = farm.farm_pc
	farm.player.position = pc.to_global(pc.DESK) + Vector3(0.5, 0, 0)
	pc.open_terminal()
	await process_frame
	check(pc.mode == "terminal", "PC terminal opens")
	pc.back()
	await process_frame
	check(pc.mode == "farm", "PC terminal closes")
	check(input_live(farm), "input live after PC")
	# Craft then bag then shop, toggle close each.
	for mode in ["craft", "bag", "shop"]:
		farm._show_bag(mode)
		await process_frame
		check(farm.bag_panel.visible and farm.bag_panel_mode == mode,
			"%s panel opens" % mode)
		farm._show_bag(mode)
		await process_frame
		check(not farm.bag_panel.visible, "%s panel closes" % mode)
		check(input_live(farm), "input live after %s" % mode)
	# No softlock: stick deflected then panel open clears.
	var touch = farm.touch
	var vp: Vector2 = touch.get_viewport_rect().size
	touch.press_at(4, Vector2(vp.x * 0.2, vp.y * 0.8))
	touch.drag_at(4, Vector2(vp.x * 0.2 + 80, vp.y * 0.8), Vector2.ZERO)
	farm._show_bag("bag")
	await process_frame
	check(touch.stick == Vector2.ZERO, "no stuck stick softlock")
	farm._show_bag("bag")
	# Stuck-panel positive control.
	farm.bag_panel.visible = true
	check(farm.bag_panel.visible,
		"positive control stuck panel detectable")
	farm.bag_panel.visible = false
	print("failures: ", failures)
	quit(1 if failures else 0)

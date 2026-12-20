extends SceneTree
## Micheal 2026-12-19: farm shop proper respectable
## interface, bars on screen, no huge useless info,
## character does not move while using it.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1
func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	farm._show_bag("shop")
	await process_frame
	await process_frame
	var panel: PanelContainer = farm.bag_panel
	var vp := root.get_visible_rect().size
	check("shop panel on screen with margins",
		panel.visible and panel.position.x >= 24.0
		and panel.position.y >= 16.0
		and panel.position.x + panel.size.x <= vp.x - 24.0
		and panel.position.y + panel.size.y <= vp.y - 16.0,
		[panel.position, panel.size, vp])
	var title: Label = panel.find_child("PanelTitle", true, false)
	var close_b: Button = panel.find_child("PanelClose", true, false)
	check("shop header bar title wallet close",
		title != null and "Farm Store" in title.text
		and close_b != null)
	check("no stock dump in shop",
		panel.find_child("PanelStock", true, false) == null)
	var rows := 0
	var bars := 0
	var compact := true
	for node in panel.find_children("", "Button", true, false):
		if node.name == "PanelClose" or not node.is_visible_in_tree():
			continue
		rows += 1
		if node.find_child("RowBar", false, false) != null:
			bars += 1
		if node.custom_minimum_size.y > 48.0:
			compact = false
	check("shop rows are compact bars", rows >= 10 and bars >= 10 and compact,
		[rows, bars])
	var scroll: ScrollContainer = panel.find_child("PanelScroll", true, false)
	# Round twenty: fat-finger law wins over slim; bar is
	# 48 with a reserved gutter so rows stay clear.
	check("scrollbar fat with gutter",
		scroll != null
		and scroll.get_v_scroll_bar().custom_minimum_size.x >= 48.0
		and scroll.vertical_scroll_mode
			== ScrollContainer.SCROLL_MODE_SHOW_ALWAYS)
	# Movement frozen while shop open, restored on close.
	var before: Vector3 = farm.player.position
	farm.touch.stick = Vector2(1, 0)
	for i in 10:
		await process_frame
	check("character does not move using shop",
		farm.player.move_input == Vector2.ZERO
		and farm.player.position.distance_to(before) < 0.05,
		[farm.player.move_input, farm.player.position, before])
	check("touch cluster hidden while shop open",
		not farm.touch.visible)
	close_b.pressed.emit()
	await process_frame
	farm.touch.stick = Vector2(1, 0)
	await process_frame
	await process_frame
	check("movement restored after close positive control",
		farm.player.move_input.length() > 0.5,
		farm.player.move_input)
	farm.touch.stick = Vector2.ZERO
	# Bag mode keeps its stock line (positive control).
	farm._show_bag("bag")
	await process_frame
	check("bag keeps stock line positive control",
		farm.bag_panel.find_child("PanelStock", true, false) != null)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

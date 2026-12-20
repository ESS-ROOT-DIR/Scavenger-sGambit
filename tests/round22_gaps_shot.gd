extends SceneTree
## Round twenty-two eyes: creator swatch grid fully
## inside the scroll width, fat scrollbar, phone aspect.
## xvfb-run godot --resolution 1280x720 -s tests/round22_gaps_shot.gd
func _init() -> void:
	root.size = Vector2i(1280, 720)
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	await process_frame
	hub._open_vessel_creator()
	for i in 10:
		await process_frame
	# Scroll creator panel to the swatches at the bottom.
	var scrolls: Array = hub.find_children("*", "ScrollContainer",
		true, false)
	for sc in scrolls:
		sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round22_gaps.png")
	var grids: Array = hub.find_children("*", "GridContainer",
		true, false)
	var cols := 0
	for g in grids:
		cols = maxi(cols, g.columns)
	print("SHOT round22 swatch columns=", cols,
		" scrolls=", scrolls.size())
	quit(0)

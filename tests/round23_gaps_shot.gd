extends SceneTree
## Round twenty-three eyes: Matches shard shop rows
## wrap the exact deal, nothing clipped, phone aspect.
## xvfb-run godot --resolution 1280x720 -s tests/round23_gaps_shot.gd
func _init() -> void:
	root.size = Vector2i(1280, 720)
	var matches = load("res://game/matches.tscn").instantiate()
	root.add_child(matches)
	await process_frame
	await process_frame
	matches._show_shard_shop()
	for i in 10:
		await process_frame
	# Scroll to the long unlock rows at the bottom.
	var scrolls: Array = matches.find_children("*",
		"ScrollContainer", true, false)
	for sc in scrolls:
		sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round23_gaps.png")
	print("SHOT round23 scrolls=", scrolls.size())
	quit(0)

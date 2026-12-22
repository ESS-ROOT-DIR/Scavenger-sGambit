extends SceneTree
## Round one hundred twenty-six eyes: classes screen seed
## corner with Copy/Paste/Back, no seed display.
## xvfb-run godot --resolution 2400x1080 \
##   -s tests/round126_seed_shot.gd
func _init() -> void:
	root.size = Vector2i(2400, 1080)
	var matches = load("res://game/matches.tscn").instantiate()
	root.add_child(matches)
	for i in 25:
		await process_frame
	matches._show_classes(false)
	for i in 15:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round126_seed_corner.png")
	print("SHOT docs/shots/round126_seed_corner.png")
	quit(0)

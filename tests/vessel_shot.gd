extends SceneTree
## Hub with Your Scavenger creator open: lore, studio, panel.
## xvfb-run godot --resolution 1280x720 -s tests/vessel_shot.gd
func _init() -> void:
	root.size = Vector2i(1280, 720)
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	await process_frame
	hub._open_vessel_creator()
	await process_frame
	hub._apply_vessel_look("female_huntress")
	for i in 15:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/vessel_creator.png")
	print("SHOT docs/shots/vessel_creator.png creator=",
		hub._vessel_creator != null)
	quit(0)

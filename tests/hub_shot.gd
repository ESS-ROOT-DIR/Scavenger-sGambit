extends SceneTree
## Hub eyes-on: profile panel, no Settings button, no portrait row.
## xvfb-run godot --resolution 1280x720 -s tests/hub_shot.gd
func _init() -> void:
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/hub_profile.png")
	print("HUB SHOT ", img.get_size())
	quit(0)

extends SceneTree
## Round fifty-one eyes: hub vine gem border meld,
## button lengths, default popped.
## xvfb-run godot --resolution 2400x1080 -s tests/round51_gaps_shot.gd
func _init() -> void:
	root.size = Vector2i(2400, 1080)
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	var out := "res://docs/shots/round51_hub.png"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
	root.get_texture().get_image().save_png(out)
	print("SHOT ", out)
	quit()

extends SceneTree
## Round thirty-one eyes: home creator face with
## pencil beside it, no big Your Scavenger button,
## Farm button stays. Phone aspect 1280x720.
## xvfb-run godot --resolution 1280x720 -s tests/round31_gaps_shot.gd
func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(path)
	print("SHOT ", path, " ", img.get_size())

func _init() -> void:
	root.size = Vector2i(1280, 720)
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	for i in 30:
		await process_frame
	await _shot("res://docs/shots/round31_home.png")
	quit(0)

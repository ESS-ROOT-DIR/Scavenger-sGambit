extends SceneTree
## Farm screenshot verify.
## xvfb-run godot --resolution 1280x720 -s tests/farm_shot.gd

func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 120:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("/tmp/farm_shot.png")
	print("FARM SHOT saved ", img.get_size())
	quit(0)

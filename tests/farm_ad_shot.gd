extends SceneTree
## Farm ad panel screenshot: xvfb-run godot --resolution 1280x720 -s tests/farm_ad_shot.gd
func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 15:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/farm_ad_panel.png")
	print("FARM AD SHOT saved ", img.get_size())
	quit(0)

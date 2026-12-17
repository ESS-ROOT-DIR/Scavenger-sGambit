extends SceneTree
func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	for i in 180:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/shots/world_detail.png")
	print("SHOT saved")
	quit(0)

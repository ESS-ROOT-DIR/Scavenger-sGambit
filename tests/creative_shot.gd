extends SceneTree
func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 45:
		await process_frame
	farm._test_mode = true
	farm._show_bag()
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/shots/creative_menu.png")
	print("SHOT saved")
	quit(0)

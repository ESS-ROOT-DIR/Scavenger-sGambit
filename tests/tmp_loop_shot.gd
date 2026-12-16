extends SceneTree
func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 30:
		await process_frame
	farm.meta.bait_stock = {"worm": 7, "glow_grub": 2}
	farm.meta.bait = 7
	farm.meta.fertilizer = 1
	farm._show_bag("shop")
	for i in 15:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/loop_shot.png")
	print("LOOP SHOT saved")
	quit(0)

extends SceneTree
func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	farm.meta.has_home_pc = true
	farm.farm_pc.acquire()
	var hut = farm.FarmLayout.hut_at()
	farm.player.position = Vector3(hut.x, 0.2, hut.y + 2.0)
	farm.cam_yaw = 0.0
	farm.cam_dist = 7.0
	for i in 90:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/hut_shot.png")
	print("HUT SHOT pc_acquired=", farm.farm_pc.acquired,
		" mode=", farm.farm_pc.mode)
	quit(0)

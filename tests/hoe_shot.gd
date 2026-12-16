extends SceneTree
func _init() -> void:
	var farm = load("res://game/farm.gd").new()
	root.add_child(farm)
	await process_frame
	await process_frame
	farm.meta.farm_plots[4] = {"state": "watered", "watered": true}
	farm._refresh_crops()
	farm.player.position = farm.plot_pos[4] + Vector3(0, 0.2, 1.6)
	farm.cam_yaw = 1.1
	farm._start_tend(4)
	farm._update_tend(0.628)
	for f in 20:
		await process_frame
		farm._update_tend(0.0)
	var img := root.get_texture().get_image()
	img.save_png("res://tests/shots/hoe_tend.png")
	print("plots=", farm.plot_pos.size(), " shot saved")
	quit(0)

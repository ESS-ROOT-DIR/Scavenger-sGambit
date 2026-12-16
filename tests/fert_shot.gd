extends SceneTree
func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 45:
		await process_frame
	farm.weather = "clear"
	farm.meta.farm_plots[4] = {"state": "half", "seed_kind": "herb",
		"watered": true, "fertilized": true,
		"half_at": int(Time.get_unix_time_from_system())}
	farm._refresh_crops()
	print("fert node: ", farm.fert_nodes[4] != null)
	farm.player.position = farm.plot_pos[4] + Vector3(0, 0.5, 2.2)
	farm.cam_yaw = 0.6
	farm.cam_dist = 9.0
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/shots/fertilizer_stones.png")
	print("SHOT saved")
	quit(0)

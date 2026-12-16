extends SceneTree
## Eyes: floating 24h timer bars over half-grown plots at
## different progress (fresh, 2 tend cuts, 4 tend cuts).
func _init() -> void:
	var farm = load("res://game/farm.gd").new()
	root.add_child(farm)
	await process_frame
	await process_frame
	var now := int(Time.get_unix_time_from_system())
	var setups := [
		{"state": "half", "half_at": now, "tend_cuts": 0},
		{"state": "half", "half_at": now, "tend_cuts": 2},
		{"state": "half", "half_at": now, "tend_cuts": 4},
	]
	for i in setups.size():
		farm.meta.farm_plots[i] = setups[i]
	farm._refresh_crops()
	for i in setups.size():
		farm._refresh_timer_bar(i)
	farm.player.position = farm.plot_pos[1] + Vector3(0, 0.2, 4.2)
	farm.cam_yaw = 0.0
	for f in 30:
		await process_frame
	var img := root.get_texture().get_image()
	img.save_png("res://tests/shots/plot_timer_bars.png")
	print("shot saved")
	quit(0)

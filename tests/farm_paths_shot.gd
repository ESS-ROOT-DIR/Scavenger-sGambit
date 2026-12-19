extends SceneTree
## Farm paths eyes-on shots: spawn looking straight up
## the stone path to the tiki hut, the paved road and
## driveway to the mailbox behind house and furnace,
## and the tiki hut close with grass roof, sitting
## logs, and edge torches.
## xvfb-run godot --resolution 2400x1080 -s tests/farm_paths_shot.gd

func _shot(farm: Node, stand: Vector2, yaw: float,
		dist: float, path: String) -> void:
	farm.player.position = Vector3(stand.x, 0.2, stand.y)
	farm.player.velocity = Vector3.ZERO
	farm.cam_yaw = yaw
	farm.cam_dist = dist
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(path)
	print("PATHS SHOT saved ", path, " ", img.get_size())

func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	print("SHOT farm added")
	farm.phase = "day"
	farm.weather = "clear"
	for i in 20:
		await process_frame
	print("PATHS hut ", farm.FarmLayout.hut_at(),
		" tiki ", farm.FarmLayout.tiki_at(),
		" spots ", farm.cooking_spots)
	# Spawn view: stone path straight ahead to the tiki
	# hut way back, dirt branch curving left to the dock.
	await _shot(farm, Vector2(0, 10), 0.0, 10.0,
		"res://docs/shots/farm_paths_spawn.png")
	# Road view: paved road behind house and furnace,
	# driveway splitting up to the mailbox.
	await _shot(farm, Vector2(9, 24),
		atan2(-1.0, 0.18), 10.0,
		"res://docs/shots/farm_paths_road.png")
	# Tiki hut close: grass roof, sitting logs, torches.
	var center: Vector2 = farm.cooking_spots["cauldron"]
	await _shot(farm, center + Vector2(0, 8.5), 0.0, 9.5,
		"res://docs/shots/farm_paths_tiki.png")
	quit(0)

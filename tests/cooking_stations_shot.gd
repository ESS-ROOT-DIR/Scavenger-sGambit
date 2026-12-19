extends SceneTree
## Tiki cooking yard eyes-on shot: farm scene, player
## in front of the grass-roof tiki hut way back, grill /
## cauldron / oven under it, sitting logs and torches.
## xvfb-run godot --resolution 2400x1080 -s tests/cooking_stations_shot.gd

func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	print("SHOT farm added")
	farm.phase = "day"
	farm.weather = "clear"
	for i in 40:
		await process_frame
	var center: Vector2 = farm.cooking_spots["cauldron"]
	var stand := center + Vector2(0, 2.0) # at cauldron: action art matches
	farm.player.position = Vector3(stand.x, 0.2, stand.y)
	farm.player.velocity = Vector3.ZERO
	farm.cam_yaw = 0.0
	farm.cam_dist = 9.0
	for i in 25:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/cooking_stations.png")
	print("COOKING STATIONS SHOT saved ", img.get_size(),
		" spots ", farm.cooking_spots,
		" hut ", farm.FarmLayout.hut_at())
	quit(0)

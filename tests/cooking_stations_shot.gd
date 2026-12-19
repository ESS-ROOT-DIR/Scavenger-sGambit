extends SceneTree
## Cooking stations eyes-on shot: farm scene, player in
## the cooking yard, camera looking at grill / tiki
## cauldron / brick oven with the hut behind.
## xvfb-run godot --resolution 2400x1080 -s tests/cooking_stations_shot.gd

func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	print("SHOT farm added")
	farm.phase = "day"
	farm.weather = "clear"
	for i in 40:
		await process_frame
	var hut: Vector2 = farm.FarmLayout.hut_at()
	var yaw: float = farm.FarmVisuals.facing_toward(hut, Vector2.ZERO)
	var door: Vector2 = farm.FarmVisuals.door_dir(yaw)
	var center: Vector2 = farm.cooking_spots["cauldron"]
	var stand := center + door * 5.2
	farm.player.position = Vector3(stand.x, 0.2, stand.y)
	farm.player.velocity = Vector3.ZERO
	farm.cam_yaw = atan2(door.x, door.y)
	farm.cam_dist = 7.5
	for i in 25:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/cooking_stations.png")
	print("COOKING STATIONS SHOT saved ", img.get_size(),
		" spots ", farm.cooking_spots)
	quit(0)

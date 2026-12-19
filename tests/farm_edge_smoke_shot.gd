extends SceneTree
## Farm edge smoke + name edit eyes-on: south rim
## rising smoke, then spawn view with the rename row
## open on the farm panel.
## xvfb-run godot --resolution 1280x720 -s tests/farm_edge_smoke_shot.gd
func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	farm.phase = "day"
	farm.weather = "clear"
	for i in 30:
		await process_frame
	# South rim: stand z 28, camera north of player
	# looking +z at smoke z 40.5.
	farm.player.position = Vector3(0, 0.2, 33)
	farm.player.velocity = Vector3.ZERO
	farm.cam_yaw = PI
	farm.cam_dist = 9.0
	for i in 60:
		await process_frame
		farm.player.position = Vector3(0, 0.2, 33)
		farm.cam_yaw = PI
		farm.cam_dist = 9.0
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/farm_edge_smoke.png")
	print("FARM EDGE SHOT streams=",
		farm.edge_smoke_refs.size())
	# Rename row open at spawn.
	farm.player.position = Vector3(0, 0.2, 10)
	farm.cam_yaw = 0.0
	farm.cam_dist = 10.0
	var edit_b = farm.find_child("FarmNameEditButton",
		true, false)
	if edit_b:
		edit_b.pressed.emit()
	for i in 20:
		await process_frame
		farm.cam_yaw = 0.0
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/farm_name_edit.png")
	print("FARM NAME EDIT SHOT saved")
	quit(0)

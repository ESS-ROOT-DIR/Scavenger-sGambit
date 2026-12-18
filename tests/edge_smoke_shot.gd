extends SceneTree
## Edge smoke eyes-on: player near south border looking out
## at the rising border particles, then farm swing on
## grasses with indicator arc + arm mid-swing.
## xvfb-run godot --resolution 1280x720 -s tests/edge_smoke_shot.gd
func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	for i in 600:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	main._started = true
	main._revealed = true
	if main._loading_overlay:
		main._loading_overlay.visible = false
	if main._panel:
		main._panel.visible = false
	for rival in main._rivals:
		rival.global_position = Vector3(-40, 2, -40)
		rival.visible = false
	for creature in main._creatures:
		creature.global_position = Vector3(40, 2, -40)
		creature.visible = false
	# South border: player z 46 looking +z at smoke z 60.5.
	main._player.global_position = main._terrain.ground_position(0.0, 46.0, 0.2)
	for i in 90:
		await process_frame
		main._cam_yaw = PI
		main._cam_pitch = 0.32
		main._cam_dist = 13.0
		main._started = true
		main._revealed = true
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/edge_smoke.png")
	print("EDGE SHOT ", img.get_size(), " streams=", main._edge_smoke.size())
	# Farm swing on grasses.
	var herb: Node3D = null
	for node in main._nodes:
		if node.kind == "herb" and not node.depleted():
			herb = node
			break
	if herb != null:
		main._player.global_position = main._terrain.ground_position(12.0, 14.0, 0.2)
		herb.global_position = main._terrain.ground_position(12.0, 12.6, 0.0)
		main._farm_cooldown = 0.0
		main._auto_farm()
		for i in 4:
			await process_frame
			main._cam_yaw = 0.0
			main._cam_pitch = 0.45
			main._cam_dist = 7.0
			main._started = true
			main._revealed = true
		await RenderingServer.frame_post_draw
		var img2 := root.get_texture().get_image()
		img2.save_png("res://docs/shots/farm_swing.png")
		print("SWING SHOT ", img2.get_size())
	# Hyperion dash/jump buttons in game.
	main._class_id = "starfall"
	main._level = 10
	main._touch.skill_class = "starfall"
	main._touch.dash_class_unlocked = true
	main._touch.jump_class_unlocked = true
	main._touch.queue_redraw()
	for i in 10:
		await process_frame
		main._class_id = "starfall"
		main._level = 10
		main._touch.skill_class = "starfall"
		main._touch.dash_class_unlocked = true
		main._touch.jump_class_unlocked = true
	await RenderingServer.frame_post_draw
	var img3 := root.get_texture().get_image()
	img3.save_png("res://docs/shots/hyperion_icons.png")
	print("HYPERION SHOT ", img3.get_size())
	quit(0)

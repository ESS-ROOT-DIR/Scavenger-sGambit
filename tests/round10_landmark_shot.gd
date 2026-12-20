extends SceneTree
## Round ten eyes-on: landmark ring + gem still build
## through the chunked singular marker path after the
## dead plural wrapper was removed.
## xvfb-run godot --resolution 1280x720 -s tests/round10_landmark_shot.gd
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
	var row: Dictionary = main._landmarks[0]
	var at: Vector2 = row["position"]
	main._player.global_position = main._terrain \
		.ground_position(at.x, at.y + 16.0, 0.2)
	for i in 90:
		await process_frame
		main._cam_yaw = 0.0
		main._cam_pitch = 0.55
		main._cam_dist = 18.0
		main._started = true
		main._revealed = true
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/round10_landmark.png")
	print("ROUND10 SHOT ", img.get_size(),
		" landmarks=", main._landmarks.size())
	quit(0)

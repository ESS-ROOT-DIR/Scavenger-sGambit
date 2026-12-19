extends SceneTree
## Landmark + lore + seasonal eyes-on: landmark structure with
## teal ground ring, lore toast, minimap diamonds, season
## signature animal in frame.
## xvfb-run godot --resolution 1280x720 -s tests/landmark_seasonal_shot.gd
func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	for i in 900:
		if main._transition_stage < 0 and main._landmarks.size() == 3:
			break
		main._tick_act_transition(0.04)
		await process_frame
	main._started = true
	main._revealed = true
	if main._loading_overlay:
		main._loading_overlay.visible = false
	if main._panel:
		main._panel.visible = false
	var row: Dictionary = main._landmarks[0]
	var at: Vector2 = row["position"]
	var dir := at.normalized()
	var stand := at - dir * 8.5
	main._player.global_position = main._terrain.ground_position(
		stand.x, stand.y, 0.2)
	main._cam_yaw = atan2(-dir.x, -dir.y)
	main._cam_pitch = 0.42
	main._cam_dist = 9.0
	# Season signature animal between player and landmark.
	var signature := {"spring": "fawn", "summer": "boar",
		"autumn": "stag", "winter": "wolf"}
	var want: String = signature[main._current_season]
	var side := Vector2(-dir.y, dir.x)
	for creature in main._creatures:
		if creature.kind == want:
			var spot := at - dir * 5.0 + side * 2.5
			creature.global_position = main._terrain.ground_position(
				spot.x, spot.y, 0.2)
			break
	# Lore toast up: step inside show range, tick, step back.
	main._player.global_position = main._terrain.ground_position(
		at.x, at.y, 0.2)
	main._tick_landmark_lore()
	main._player.global_position = main._terrain.ground_position(
		stand.x, stand.y, 0.2)
	for i in 35:
		await process_frame
		main._started = true
		main._revealed = true
		main._cam_yaw = atan2(-dir.x, -dir.y)
		main._cam_pitch = 0.42
		main._cam_dist = 9.0
		if main._minimap:
			main._minimap.queue_redraw()
	main._show_toast(main._lore_toast_text)
	main._toast_left = 4.0
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/landmark_seasonal.png")
	print("LANDMARK SHOT ", img.get_size(), " kind=", row["kind"],
		" season=", main._current_season, " toast=", main._toast)
	quit()

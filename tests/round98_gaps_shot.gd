extends SceneTree
## Round ninety-eight eyes: Vulcan walking forward
## no attack, jump, camera behind and side.
## xvfb-run godot --resolution 1600x900 -s tests/round98_gaps_shot.gd
func _shot(class_id: String, cam_yaw: float,
		name: String) -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	main.build_act(0)
	await process_frame
	main._start_run(class_id)
	await process_frame
	main._started = true
	main._revealed = true
	main._run_over = false
	main._transition_stage = -1
	main._panel.visible = false
	main._panel_id = ""
	if main._loading_overlay:
		main._loading_overlay.visible = false
	for r in main._rivals:
		if r.brain: r.brain.enabled = false
		r.global_position += Vector3(40, 0, 40)
	main._level = 1
	main._recompute_stats(true)
	main._player.global_position = \
		main._terrain.ground_position(0, 0, 0.2)
	main._player.velocity = Vector3.ZERO
	main._cam_yaw = cam_yaw
	main._cam_pitch = 0.35
	main._cam_dist = 9.0
	main._player.facing_yaw = 0.0
	main._touch.stick = Vector2(0, -1)
	main._touch.attack_held = false
	for i in 30:
		main._process(1.0 / 60.0)
		await physics_frame
	main._on_jump()
	for i in 12:
		main._process(1.0 / 60.0)
		await physics_frame
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/" + name)
	print("SHOT ", name, " pos=", main._player.global_position,
		" facing=", main._player.facing_yaw,
		" cam=", main._cam_yaw)
	main._touch.stick = Vector2.ZERO
	main.queue_free()
	await process_frame
	await process_frame

func _init() -> void:
	root.size = Vector2i(1600, 900)
	await _shot("bomber", 0.0, "round98_vulcan_jump_back.png")
	await _shot("bomber", PI / 2.0, "round98_vulcan_jump_side.png")
	await _shot("shield", 0.0, "round98_atlas_jump_back.png")
	quit(0)

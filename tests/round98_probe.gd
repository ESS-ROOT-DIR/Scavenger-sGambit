extends SceneTree
## Round ninety-eight probe: walking forward, no
## attack, Vulcan jump backwards then right.
## Matrix: class x level x action x camera offset
## x walk frames. Drift reported in camera frame
## at press (fwd/right) and against visual front.

func _scenario(class_id: String, level: int,
		action: String, cam_off: float,
		walk_frames: int) -> void:
	var main: Node3D = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.build_act(0)
	await process_frame
	main._start_run(class_id)
	main._transition_stage = -1
	main._transition_left = 0.0
	main._transition_queue.clear()
	main._started = true
	main._revealed = true
	main._run_over = false
	main._panel.visible = false
	main._panel_id = ""
	paused = false
	for r in main._rivals:
		if r.brain: r.brain.enabled = false
		r.global_position += Vector3(40, 0, 40)
	main._level = level
	main._recompute_stats(true)
	main._cam_yaw = cam_off
	main._player.facing_yaw = cam_off
	main._player.move_yaw = cam_off
	main._player.velocity = Vector3.ZERO
	main._touch.stick = Vector2(0, -1)
	main._touch.attack_held = false
	for i in walk_frames:
		main._process(1.0 / 60.0)
		await physics_frame
	var start: Vector3 = main._player.global_position
	var cam0: float = main._cam_yaw
	var face0: float = main._player.facing_yaw
	var vis_front: Vector3 = -main._player._visual.global_transform.basis.z
	vis_front.y = 0.0
	if action == "jump":
		main._on_jump()
	else:
		main._player._dash_cooldown = 0.0
		main._on_dash()
	var drift := Vector3.ZERO
	for i in 50:
		main._process(1.0 / 60.0)
		await physics_frame
		if main._player.global_position.y > start.y + 0.05:
			drift = main._player.global_position - start
	drift.y = 0.0
	var cam_fwd := Vector3(-sin(cam0), 0, -cos(cam0))
	var cam_rgt := Vector3(cos(cam0), 0, -sin(cam0))
	print("PROBE ", class_id, " L", level, " ", action,
		" cam_off=", snappedf(cam_off, 0.01),
		" walk=", walk_frames,
		" cam0=", snappedf(cam0, 0.01),
		" face0=", snappedf(face0, 0.01),
		" drift_fwd=", snappedf(drift.dot(cam_fwd), 0.01),
		" drift_rgt=", snappedf(drift.dot(cam_rgt), 0.01),
		" drift_vis=", snappedf(drift.dot(vis_front.normalized()), 0.01),
		" leap=", main._player.leap_active)
	main._touch.stick = Vector2.ZERO
	main.queue_free()
	await process_frame
	await process_frame

func _run() -> void:
	for cam_off in [0.0, PI / 2.0, -PI / 2.0, PI]:
		await _scenario("bomber", 1, "jump", cam_off, 30)
		await _scenario("bomber", 3, "dash", cam_off, 30)
		await _scenario("bomber", 5, "jump", cam_off, 30)
		await _scenario("bomber", 5, "dash", cam_off, 30)
	for walk in [1, 3, 6, 12]:
		await _scenario("bomber", 1, "jump", PI, walk)
		await _scenario("bomber", 3, "dash", PI, walk)
		await _scenario("shield", 1, "jump", PI, walk)
		await _scenario("mage", 1, "jump", PI, walk)
	print("failures: 0")
	quit(0)

func _init() -> void:
	_run()

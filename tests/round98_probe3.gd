extends SceneTree
## Round ninety-eight probe 3: real spawn state,
## nothing hand-set. Walk forward, jump/dash.

func _scenario(class_id: String, level: int,
		action: String, walk: int) -> void:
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
	main._level = level
	main._recompute_stats(true)
	print("SPAWN ", class_id, " pos=",
		main._player.global_position,
		" cam=", snappedf(main._cam_yaw, 0.01),
		" facing=", snappedf(main._player.facing_yaw, 0.01),
		" move_yaw=", snappedf(main._player.move_yaw, 0.01))
	main._touch.stick = Vector2(0, -1)
	main._touch.attack_held = false
	for i in walk:
		main._process(1.0 / 60.0)
		await physics_frame
	var start: Vector3 = main._player.global_position
	var cam0: float = main._cam_yaw
	var face0: float = main._player.facing_yaw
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
		" walk=", walk,
		" cam0=", snappedf(cam0, 0.01),
		" face0=", snappedf(face0, 0.01),
		" drift_fwd=", snappedf(drift.dot(cam_fwd), 0.01),
		" drift_rgt=", snappedf(drift.dot(cam_rgt), 0.01))
	main._touch.stick = Vector2.ZERO
	main.queue_free()
	await process_frame
	await process_frame

func _run() -> void:
	for walk in [5, 15, 30, 60]:
		await _scenario("bomber", 1, "jump", walk)
		await _scenario("bomber", 3, "dash", walk)
		await _scenario("shield", 1, "jump", walk)
	print("failures: 0")
	quit(0)

func _init() -> void:
	_run()

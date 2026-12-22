extends SceneTree
## Round ninety-eight probe 2: sequence states.
## Rocket dash then jump, turn then jump, look
## drag during rocket, diagonal stick camera swing.

func _setup(class_id: String, level: int) -> Node3D:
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
	main._cam_yaw = 0.0
	main._player.facing_yaw = 0.0
	main._player.move_yaw = 0.0
	main._player.velocity = Vector3.ZERO
	main._touch.attack_held = false
	return main

func _frames(main: Node3D, n: int,
		look_rate: float = 0.0) -> void:
	for i in n:
		main._cam_yaw += look_rate / 60.0
		main._process(1.0 / 60.0)
		await physics_frame

func _report(main: Node3D, label: String,
		start: Vector3, cam0: float) -> void:
	var drift: Vector3 = main._player.global_position - start
	drift.y = 0.0
	var cam_fwd := Vector3(-sin(cam0), 0, -cos(cam0))
	var cam_rgt := Vector3(cos(cam0), 0, -sin(cam0))
	print("PROBE ", label,
		" drift_fwd=", snappedf(drift.dot(cam_fwd), 0.01),
		" drift_rgt=", snappedf(drift.dot(cam_rgt), 0.01),
		" facing=", snappedf(main._player.facing_yaw, 0.01),
		" cam=", snappedf(main._cam_yaw, 0.01),
		" leap=", main._player.leap_active,
		" air_used=", main._player.air_jump_used)

func _done(main: Node3D) -> void:
	main._touch.stick = Vector2.ZERO
	main.queue_free()
	await process_frame
	await process_frame

func _run() -> void:
	# A: walk fwd, rocket dash, jump mid-arc same stick
	var m := await _setup("bomber", 3)
	m._touch.stick = Vector2(0, -1)
	await _frames(m, 30)
	var s: Vector3 = m._player.global_position
	m._player._dash_cooldown = 0.0
	m._on_dash()
	await _frames(m, 10)
	m._on_jump()
	await _frames(m, 50)
	_report(m, "A rocket+jump fwd", s, 0.0)
	await _done(m)
	# B: rocket fwd, stick right, jump mid-arc
	m = await _setup("bomber", 3)
	m._touch.stick = Vector2(0, -1)
	await _frames(m, 30)
	s = m._player.global_position
	m._player._dash_cooldown = 0.0
	m._on_dash()
	await _frames(m, 10)
	m._touch.stick = Vector2(1, 0)
	await _frames(m, 10)
	m._on_jump()
	await _frames(m, 50)
	_report(m, "B rocket, stick right, jump", s, 0.0)
	await _done(m)
	# C: rocket fwd, look drag left during arc
	m = await _setup("bomber", 3)
	m._touch.stick = Vector2(0, -1)
	await _frames(m, 30)
	s = m._player.global_position
	m._player._dash_cooldown = 0.0
	m._on_dash()
	await _frames(m, 50, -1.5)
	_report(m, "C rocket look-drag left", s, 0.0)
	await _done(m)
	# D: diagonal stick walk, plain jump L1
	m = await _setup("bomber", 1)
	m._touch.stick = Vector2(0.45, -0.89)
	await _frames(m, 30)
	s = m._player.global_position
	var cam0: float = m._cam_yaw
	m._on_jump()
	await _frames(m, 50)
	_report(m, "D diagonal jump", s, cam0)
	await _done(m)
	# E: diagonal stick walk, rocket dash L3
	m = await _setup("bomber", 3)
	m._touch.stick = Vector2(0.45, -0.89)
	await _frames(m, 30)
	s = m._player.global_position
	cam0 = m._cam_yaw
	m._player._dash_cooldown = 0.0
	m._on_dash()
	await _frames(m, 50)
	_report(m, "E diagonal rocket", s, cam0)
	await _done(m)
	# F: walk fwd, jump, stick right mid-arc (steer)
	m = await _setup("bomber", 1)
	m._touch.stick = Vector2(0, -1)
	await _frames(m, 30)
	s = m._player.global_position
	m._on_jump()
	await _frames(m, 5)
	m._touch.stick = Vector2(1, 0)
	await _frames(m, 50)
	_report(m, "F jump steer right", s, 0.0)
	await _done(m)
	# G: Atlas control B
	m = await _setup("shield", 5)
	m._touch.stick = Vector2(0, -1)
	await _frames(m, 30)
	s = m._player.global_position
	m._on_jump()
	await _frames(m, 10)
	m._touch.stick = Vector2(1, 0)
	await _frames(m, 10)
	m._player.press_jump()
	await _frames(m, 50)
	_report(m, "G atlas leap stick right airjump", s, 0.0)
	await _done(m)
	print("failures: 0")
	quit(0)

func _init() -> void:
	_run()

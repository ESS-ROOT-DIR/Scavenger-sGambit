extends SceneTree
func _setup(class_id: String, level: int) -> Node3D:
	var main: Node3D = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.build_act(0)
	await process_frame
	main._start_run(class_id)
	main._transition_stage = -1
	main._transition_queue.clear()
	main._started = true
	main._revealed = true
	main._run_over = false
	main._panel.visible = false
	main._panel_id = ""
	paused = false
	main._restore_player_body()
	for r in main._rivals:
		if r.brain: r.brain.enabled = false
		r.global_position += Vector3(40, 0, 40)
	main._level = level
	main._recompute_stats(true)
	return main
func _frames(main: Node3D, n: int) -> void:
	for i in n:
		main._process(1.0 / 60.0)
		await physics_frame
func _front(main: Node3D) -> Vector3:
	var p: Node3D = main._player
	var toes: Array = p.find_children("ToeBox", "", true, false)
	var eyes: Array = p.find_children("EyeWhite", "", true, false)
	var f := Vector3.ZERO
	for t in toes: f += (t as Node3D).global_position - p.global_position
	for e in eyes: f += (e as Node3D).global_position - p.global_position
	f.y = 0.0
	return f.normalized() if f.length() > 0.01 else Vector3.ZERO
func _case(class_id: String, level: int, action: String, stick: Vector2, cam: float) -> void:
	var m := await _setup(class_id, level)
	m._cam_yaw = cam
	m._player.facing_yaw = cam
	m._player.move_yaw = cam
	m._touch.stick = stick
	m._touch.attack_held = false
	await _frames(m, 30)
	var front := _front(m)
	var facing: Vector3 = m._player.facing
	var start: Vector3 = m._player.global_position
	if action == "jump": m._on_jump()
	else:
		m._player._dash_cooldown = 0.0
		m._on_dash()
	var drift := Vector3.ZERO
	for i in 60:
		m._process(1.0 / 60.0)
		await physics_frame
		if m._player.global_position.y > start.y + 0.05:
			drift = m._player.global_position - start
	drift.y = 0.0
	var cam_fwd := Vector3(-sin(cam), 0, -cos(cam))
	print(class_id, " L", level, " ", action, " stick=", stick,
		" cam=", snappedf(cam, 0.01),
		" front=", front, " facing=", facing,
		" front_dot_facing=", snappedf(front.dot(facing), 0.01),
		" drift=", drift,
		" drift_dot_front=", snappedf(drift.normalized().dot(front), 0.01) if drift.length() > 0.1 else 0.0,
		" drift_dot_camfwd=", snappedf(drift.normalized().dot(cam_fwd), 0.01) if drift.length() > 0.1 else 0.0,
		" len=", snappedf(drift.length(), 0.01))
	m._touch.stick = Vector2.ZERO
	m.queue_free()
	await process_frame
	await process_frame
func _run() -> void:
	for class_id in ["shield", "archer", "climber", "bomber", "mage", "healer", "phantom", "monk", "starfall"]:
		await _case(class_id, 1, "jump", Vector2.ZERO, 0.0)
		await _case(class_id, 1, "jump", Vector2(0, -1), 0.0)
		await _case(class_id, 3, "dash", Vector2.ZERO, 0.0)
		await _case(class_id, 5, "jump", Vector2.ZERO, 0.0)
	await _case("bomber", 3, "dash", Vector2.ZERO, 1.1)
	await _case("bomber", 3, "dash", Vector2.ZERO, -2.2)
	await _case("bomber", 1, "jump", Vector2.ZERO, 1.1)
	quit(0)
func _init() -> void:
	_run()

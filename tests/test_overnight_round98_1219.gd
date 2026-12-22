extends SceneTree
## Round ninety-eight (Micheal 2026-12-22 07:01
## EST): "wasn't holding attack. literally walking
## forward and would jump backwards and now right."
## Round ninety-seven's attack-snap premise is
## withdrawn: no attack held. Probe matrix (real
## main, stick forward, no attack, camera aligned
## and swung, real spawn) travels clean, so the
## phone state is one where facing and wish have
## split: facing left pointing right/back from an
## earlier snap, farm swing, or camera swing, then
## a facing-travel ability (rocket boost, leap,
## dash, blink) reads the stale facing while he
## walks forward. Law: while the stick is held,
## travel reads the stick wish, the same direction
## he is walking; facing buys travel only standing.
## Body stays aligned with travel through the arc:
## stick turning mid-rocket must not rotate the
## visual body away from where it is flying.

var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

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
	main._restore_player_body()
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

func _frames(main: Node3D, n: int) -> void:
	for i in n:
		main._process(1.0 / 60.0)
		await physics_frame

func _done(main: Node3D) -> void:
	main._touch.stick = Vector2.ZERO
	main.queue_free()
	await process_frame
	await process_frame

## Walk forward, split facing right, press action,
## measure airborne drift in camera frame.
func _split_drift(class_id: String, level: int,
		action: String, split_yaw: float) -> Vector2:
	var m := await _setup(class_id, level)
	m._touch.stick = Vector2(0, -1)
	await _frames(m, 30)
	# Facing split from wish, no attack held: the
	# stale-facing state the phone reached.
	m._player.facing_yaw = split_yaw
	var start: Vector3 = m._player.global_position
	if action == "jump":
		m._on_jump()
	else:
		m._player._dash_cooldown = 0.0
		m._on_dash()
	var drift := Vector3.ZERO
	for i in 50:
		m._process(1.0 / 60.0)
		await physics_frame
		if m._player.global_position.y > start.y + 0.05:
			drift = m._player.global_position - start
	drift.y = 0.0
	await _done(m)
	# Camera yaw 0: forward -z, right +x.
	return Vector2(-drift.z, drift.x)

func _run() -> void:
	# Plain jump control: wish-steered already.
	var d := await _split_drift("bomber", 1, "jump", -PI / 2.0)
	check("walking forward jump travels forward",
		d.x > 1.5 and absf(d.y) < 0.6, d)
	# Rocket boost with facing split right.
	d = await _split_drift("bomber", 3, "dash", -PI / 2.0)
	check("walking forward rocket travels forward",
		d.x > 3.0 and absf(d.y) < 0.9, d)
	# Rocket boost with facing split backwards.
	d = await _split_drift("bomber", 3, "dash", PI)
	check("rocket never travels backwards walking",
		d.x > 3.0 and absf(d.y) < 0.9, d)
	# Atlas leap same seam.
	d = await _split_drift("shield", 5, "jump", -PI / 2.0)
	check("walking forward leap travels forward",
		d.x > 3.0 and absf(d.y) < 0.9, d)
	# Merlin blink same seam: instant travel.
	var m := await _setup("mage", 3)
	m._touch.stick = Vector2(0, -1)
	await _frames(m, 30)
	m._player.facing_yaw = -PI / 2.0
	var bstart: Vector3 = m._player.global_position
	m._player._dash_cooldown = 0.0
	m._on_dash()
	await _frames(m, 5)
	var bdrift: Vector3 = m._player.global_position - bstart
	check("walking forward blink travels forward",
		-bdrift.z > 3.0 and absf(bdrift.x) < 1.2, bdrift)
	await _done(m)
	# Standing: facing still buys travel (round
	# seventy-five law preserved).
	m = await _setup("bomber", 3)
	m._touch.stick = Vector2.ZERO
	await _frames(m, 30)
	m._player.facing_yaw = -PI / 2.0
	var sstart: Vector3 = m._player.global_position
	m._player._dash_cooldown = 0.0
	m._on_dash()
	await _frames(m, 50)
	var sdrift: Vector3 = m._player.global_position - sstart
	sdrift.y = 0.0
	check("standing rocket travels facing",
		sdrift.x > 3.0 and absf(sdrift.z) < 0.9,
		[sdrift, m._level, m._player._dash_cooldown,
		m._player.leap_active, m._player_stunned(),
		m._menu_paused(), sstart,
		m._player.global_position, paused,
		m._panel.visible, m._panel_id,
		m._player.velocity, m._player.is_on_floor()])
	await _done(m)
	# Backpedal: stick back, rocket still travels
	# facing forward, never backwards (round
	# seventy-five law).
	m = await _setup("bomber", 3)
	m._touch.stick = Vector2(0, 1)
	await _frames(m, 30)
	m._player.facing_yaw = 0.0
	var bstart2: Vector3 = m._player.global_position
	m._player._dash_cooldown = 0.0
	m._on_dash()
	var bdrift2 := Vector3.ZERO
	for i in 50:
		m._process(1.0 / 60.0)
		await physics_frame
		if m._player.global_position.y > bstart2.y + 0.05:
			bdrift2 = m._player.global_position - bstart2
	check("backpedal rocket travels facing",
		-bdrift2.z > 3.0 and absf(bdrift2.x) < 0.9, bdrift2)
	await _done(m)
	# Body aligned with travel through the arc:
	# stick right mid-rocket must not rotate the
	# visual body away from its flight direction.
	m = await _setup("bomber", 3)
	m._touch.stick = Vector2(0, -1)
	await _frames(m, 30)
	m._player._dash_cooldown = 0.0
	m._on_dash()
	await _frames(m, 8)
	m._touch.stick = Vector2(1, 0)
	var min_dot := 1.0
	for i in 25:
		m._process(1.0 / 60.0)
		await physics_frame
		if m._player.leap_active \
				and not m._player.is_on_floor():
			var vis: Vector3 = \
				-m._player._visual.global_transform.basis.z
			vis.y = 0.0
			var vel := Vector3(m._player.velocity.x,
				0, m._player.velocity.z)
			if vis.length() > 0.01 and vel.length() > 0.5:
				min_dot = minf(min_dot,
					vis.normalized().dot(vel.normalized()))
	check("body aligned with rocket travel",
		min_dot > 0.85, min_dot)
	await _done(m)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

func _init() -> void:
	_run()

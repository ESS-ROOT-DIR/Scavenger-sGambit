extends SceneTree
## Round one hundred (Micheal 2026-12-22 07:53
## EST): walking forward jump normal, standing
## still jumping backwards; once bouncing
## backwards, jump control is lost (state latch).
## Plus Wisp shield stacks to 20% max HP.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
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
	main._cam_yaw = 0.0
	main._player.facing_yaw = 0.0
	main._player.move_yaw = 0.0
	main._player.velocity = Vector3.ZERO
	main._touch.attack_held = false
	main._touch.stick = Vector2.ZERO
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
func _drift(main: Node3D, start: Vector3) -> Vector3:
	var drift := Vector3.ZERO
	for i in 60:
		main._process(1.0 / 60.0)
		await physics_frame
		if main._player.global_position.y > start.y + 0.05:
			drift = main._player.global_position - start
	drift.y = 0.0
	return drift
func _run() -> void:
	# Standing still, every class, plain jump:
	# no horizontal travel at all.
	var worst := 0.0
	for class_id in ["shield", "climber", "bomber", "mage", "healer", "phantom", "monk", "starfall"]:
		var m := await _setup(class_id, 1)
		await _frames(m, 30)
		var start: Vector3 = m._player.global_position
		m._on_jump()
		var d := await _drift(m, start)
		worst = maxf(worst, d.length())
		await _done(m)
	check("standing jump no travel all classes", worst < 0.25, worst)
	# Walking forward control (Micheal: normal).
	var m := await _setup("bomber", 1)
	m._touch.stick = Vector2(0, -1)
	await _frames(m, 30)
	var start: Vector3 = m._player.global_position
	m._on_jump()
	var d := await _drift(m, start)
	check("walking forward jump forward", -d.z > 1.5 and absf(d.x) < 0.6, d)
	await _done(m)
	# Latch: a backwards leap state left armed
	# (slope bounce landing never cleared it)
	# must not own the next standing jump.
	m = await _setup("bomber", 1)
	await _frames(m, 30)
	m._player.leap_active = true
	m._player._leap_velocity = Vector3(0, 0, 8.1)
	m._player.jump_arc_active = true
	start = m._player.global_position
	m._on_jump()
	d = await _drift(m, start)
	check("latched backwards leap cannot own jump", d.length() < 0.25, d)
	check("jump press clears leap latch", not m._player.leap_active, m._player.leap_active)
	await _done(m)
	# Control returns mid-arc after a latch:
	# stick forward steers the jump forward.
	m = await _setup("bomber", 1)
	await _frames(m, 30)
	m._player.leap_active = true
	m._player._leap_velocity = Vector3(0, 0, 8.1)
	start = m._player.global_position
	m._on_jump()
	m._touch.stick = Vector2(0, -1)
	d = await _drift(m, start)
	check("jump control returns after latch", -d.z > 1.0, d)
	await _done(m)
	# Rocket landing clears leap state on a real
	# floor (isolated body; main fixture terrain is
	# transition-staged): touchdown after airborne
	# clears even on a bounce vy sign.
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(80, 1, 80)
	floor_shape.shape = box
	floor_shape.position.y = -0.5
	floor_body.add_child(floor_shape)
	root.add_child(floor_body)
	var body: CharacterBody3D = load("res://game/player.gd").new()
	root.add_child(body)
	body.global_position = Vector3(0, 0.1, 20)
	for i in 20: await physics_frame
	body.facing_yaw = 0.0
	body.move_input = Vector2.ZERO
	body.press_heroic_leap()
	var saw_air := false
	var cleared := false
	for i in 90:
		await physics_frame
		if not body.is_on_floor():
			saw_air = true
		elif saw_air and not body.leap_active:
			cleared = true
			break
	check("rocket landing clears leap state",
		saw_air and cleared and not body.leap_active,
		[saw_air, cleared, body.leap_active, body.is_on_floor(), body.velocity, body.global_position])
	# Standing rocket after landing travels facing.
	for i in 10: await physics_frame
	var rstart: Vector3 = body.global_position
	body.facing_yaw = 0.0
	body.move_input = Vector2.ZERO
	body.press_heroic_leap()
	var rdrift := Vector3.ZERO
	for i in 60:
		await physics_frame
		if body.global_position.y > rstart.y + 0.05:
			rdrift = body.global_position - rstart
	rdrift.y = 0.0
	check("standing rocket after landing forward", -rdrift.z > 3.0 and absf(rdrift.x) < 0.9, rdrift)
	body.queue_free()
	floor_body.queue_free()
	await process_frame
	# Wisp shield stacks to 20% max HP.
	const Comp := preload("res://addons/companions/companions.gd")
	check("wisp shield cap twenty percent",
		Comp.SPRITE_SHIELD_CAP_FRAC == 0.20, Comp.SPRITE_SHIELD_CAP_FRAC)
	m = await _setup("bomber", 1)
	await _frames(m, 5)
	var max_hp: float = m._player_health.max_health
	m._player_health.top_up_bubble(max_hp * Comp.SPRITE_SHIELD_CAP_FRAC, "wisp")
	var pool: float = m._player_health.bubble_pool("wisp")
	check("wisp pool stacks to twenty percent",
		absf(pool - max_hp * 0.20) < 0.01, [pool, max_hp])
	await _done(m)
	var fc: Resource = load("res://data/weapons/firecracker.tres")
	var bomb: Resource = load("res://data/weapons/bomb.tres")
	var rocket: Resource = load("res://data/weapons/cluster_bomb.tres")
	check("vulcan aoe radius plus one fire dot three",
		fc.splash_radius == 1.0 and bomb.splash_radius == 4.5
		and rocket.splash_radius == 5.5
		and fc.splash_frac == 1.0 and bomb.splash_frac == 1.0
		and rocket.splash_frac == 1.0
		and fc.fire_dot_seconds == 3.0
		and bomb.fire_dot_seconds == 3.0
		and rocket.fire_dot_seconds == 3.0,
		[fc.splash_radius, bomb.splash_radius, rocket.splash_radius])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
func _init() -> void:
	_run()

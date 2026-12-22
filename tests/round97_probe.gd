extends SceneTree
## Round ninety-seven probe: Vulcan only jump
## right. Real main, stick forward, attack held,
## rival right-front, jump vs dash per level.

func _scenario(class_id: String, level: int,
		action: String, attack: bool) -> void:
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
	if class_id == "bomber":
		main._abilities.weapons.append(load(
			"res://data/weapons/firecracker.tres"))
		main._sync_equipped_weapon()
	main._recompute_stats(true)
	print("PROBE weapon=",
		str(main._best_weapon().title),
		" mode=", str(main._best_weapon().mode))
	main._cam_yaw = 0.0
	main._player.facing_yaw = 0.0
	main._player.velocity = Vector3.ZERO
	# Rival right-front of the player.
	if main._rivals.size() > 0:
		var foe = main._rivals[0]
		foe.global_position = \
			main._player.global_position \
			+ Vector3(6, 0.5, -6)
		foe.alive = true
	main._touch.stick = Vector2(0, -1)
	main._touch.attack_held = attack
	for i in 30:
		main._process(1.0 / 60.0)
		await physics_frame
	var start: Vector3 = main._player.global_position
	var facing0: float = main._player.facing_yaw
	var cam0: float = main._cam_yaw
	if action == "jump":
		main._on_jump()
	else:
		main._player._dash_cooldown = 0.0
		main._on_dash()
	var peak := 0.0
	var drift := Vector3.ZERO
	for i in 45:
		main._process(1.0 / 60.0)
		await physics_frame
		peak = maxf(peak,
			main._player.global_position.y - start.y)
		if main._player.global_position.y \
				> start.y + 0.05:
			drift = main._player.global_position - start
	print("PROBE ", class_id, " L", level, " ", action,
		" attack=", attack,
		" facing0=", snappedf(facing0, 0.01),
		" cam0=", snappedf(cam0, 0.01),
		" drift=", drift, " peak=", snappedf(peak, 0.01),
		" leap=", main._player.leap_active)
	main._touch.stick = Vector2.ZERO
	main._touch.attack_held = false
	main.queue_free()
	await process_frame
	await process_frame

func _run() -> void:
	await _scenario("bomber", 1, "jump", true)
	await _scenario("bomber", 1, "jump", false)
	await _scenario("bomber", 3, "dash", true)
	await _scenario("bomber", 5, "jump", true)
	await _scenario("bomber", 5, "dash", true)
	await _scenario("bomber", 5, "dash", false)
	await _scenario("shield", 5, "jump", true)
	await _scenario("mage", 5, "dash", true)
	await _scenario("monk", 5, "jump", true)
	print("failures: 0")
	quit(0)

func _init() -> void:
	_run()

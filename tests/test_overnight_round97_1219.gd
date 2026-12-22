extends SceneTree
## Round ninety-seven (Micheal 2026-12-22 06:50 EST):
## "explain why Vulcan is the only one with a fucked
## up jump, please? now he's jumping to the right"
## and "Vulcan reflect melee range only", corrected
## twice: attacker within melee range, any hit
## type, rival hits only, never a bat. Not
## melee-hit-only.
##
## Mechanism: Vulcan is the only class with all
## three at once. His weapon is a projectile, so
## holding Attack snaps character facing onto the
## target every frame, overriding the movement
## facing. His dash tech is the rocket boost riding
## the heroic leap trajectory, which travels
## character facing locked for the whole arc. And
## at level 5 his jump button is the big bomb, so
## the rocket is the jump he feels. Stick forward,
## camera forward, rival right-front, attack held:
## facing snapped -0.83 rad and the leap drifted
## (5.17, -4.73), diagonal right, while the regular
## jump on the same input drifted straight forward.
## Atlas leaps facing too but his weapon is melee,
## so no projectile snap steals his facing at range.
##
## Law: aim snap is for the shot, never for travel.
## While the stick is held, movement owns facing;
## standing, the snap still faces the target.
## Reflect: rival attacker within melee range,
## any hit type. A far hit of any type and a
## close bat land normally and never spend ICD.

var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func _main_bomber(level: int) -> Node3D:
	var main: Node3D = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.build_act(0)
	await process_frame
	main._start_run("bomber")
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
	main._abilities.weapons.append(load(
		"res://data/weapons/firecracker.tres"))
	main._sync_equipped_weapon()
	main._recompute_stats(true)
	main._cam_yaw = 0.0
	main._player.facing_yaw = 0.0
	main._player.velocity = Vector3.ZERO
	if main._rivals.size() > 0:
		var foe = main._rivals[0]
		foe.global_position = \
			main._player.global_position \
			+ Vector3(6, 0.5, -6)
		foe.alive = true
	return main

func _attacker(main: Node, offset: Vector3,
		rival: bool = true) -> Node3D:
	var body := Node3D.new()
	if rival:
		body.set_meta("rival_name", "Tester")
	main.add_child(body)
	body.global_position = main._player.global_position \
		+ offset
	var health: Node = load(
		"res://addons/combat/health.gd").new()
	health.name = "Health"
	health.max_health = 500.0
	health.health = 500.0
	health.team = "rival:tester"
	body.add_child(health)
	return body

func _fire_total(body: Node3D) -> float:
	var se: Node = body.get_node_or_null("StatusEffects")
	if se == null:
		return 0.0
	var total := 0.0
	for entry in se._entries.get("fire", []):
		total += float(entry.get("dps", 0.0)) \
			* float(entry.get("left", 0.0))
	return total

func _run() -> void:
	await process_frame

	# Stick forward, attack held, rival right-front:
	# facing stays movement facing, rocket travels
	# forward, never diagonal right at the target.
	var main := await _main_bomber(5)
	main._touch.stick = Vector2(0, -1)
	main._touch.attack_held = true
	for i in 30:
		main._process(1.0 / 60.0)
		await physics_frame
	check("stick held snap does not steal facing",
		absf(main._player.facing_yaw) < 0.2,
		main._player.facing_yaw)
	var start: Vector3 = main._player.global_position
	main._player._dash_cooldown = 0.0
	main._on_dash()
	var drift := Vector3.ZERO
	for i in 45:
		main._process(1.0 / 60.0)
		await physics_frame
		if main._player.global_position.y \
				> start.y + 0.05:
			drift = main._player.global_position - start
	check("rocket boost travels stick forward",
		drift.z < -3.0 and absf(drift.x) < 0.6, drift)
	main._touch.stick = Vector2.ZERO
	main._touch.attack_held = false
	main.queue_free()
	await process_frame
	await process_frame

	# Standing control: no stick, attack held, the
	# snap still faces the target for the shot.
	main = await _main_bomber(5)
	main._touch.attack_held = true
	for i in 30:
		main._process(1.0 / 60.0)
		await physics_frame
	check("standing snap still faces target",
		main._player.facing_yaw < -0.4,
		main._player.facing_yaw)
	main._touch.attack_held = false
	main.queue_free()
	await process_frame
	await process_frame

	# Reflect: rival attacker within melee range,
	# any hit type, never a bat.
	main = await _main_bomber(9)
	main._player.facing_yaw = 0.0 # facing -z
	var bat := _attacker(main, Vector3(0, 0, 2), false)
	var hp_bat: float = main._player_health.health
	main._player_health.take_hit({
		"damage": 30.0, "kind": "bite",
		"mode": "melee",
		"team": "creature", "from": bat})
	check("bat back hit lands no reflect",
		main._player_health.health < hp_bat
		and _fire_total(bat) == 0.0
		and float(bat.get_meta(
			"stun_left", 0.0)) == 0.0,
		[hp_bat, main._player_health.health])
	var shooter := _attacker(main, Vector3(0, 0, 8))
	var hp0: float = main._player_health.health
	main._player_health.take_hit({
		"damage": 30.0, "kind": "pierce",
		"mode": "projectile",
		"team": "rival:tester", "from": shooter})
	check("far rival projectile lands no reflect",
		main._player_health.health < hp0
		and _fire_total(shooter) == 0.0
		and float(shooter.get_meta(
			"stun_left", 0.0)) == 0.0,
		[hp0, main._player_health.health])
	# A melee-mode hit from far behind also lands:
	# distance is the gate, never the hit type, and
	# neither far hit spent the ICD.
	var far_melee := _attacker(main, Vector3(0, 0, 10))
	hp0 = main._player_health.health
	main._player_health.take_hit({
		"damage": 30.0, "kind": "slash",
		"mode": "melee",
		"team": "rival:tester", "from": far_melee})
	check("far rival melee lands no reflect",
		main._player_health.health < hp0
		and _fire_total(far_melee) == 0.0
		and float(far_melee.get_meta(
			"stun_left", 0.0)) == 0.0,
		[hp0, main._player_health.health,
			_fire_total(far_melee)])
	# The same rival inside melee range reflects a
	# projectile back hit: any hit type counts once
	# the attacker is close enough.
	var close_shooter := _attacker(
		main, Vector3(0, 0, 2))
	hp0 = main._player_health.health
	var dealt: float = main._player_health.take_hit({
		"damage": 30.0, "kind": "pierce",
		"mode": "projectile",
		"team": "rival:tester",
		"from": close_shooter})
	check("close rival projectile reflects",
		dealt == 0.0
		and main._player_health.health == hp0
		and _fire_total(close_shooter) > 0.0
		and absf(float(close_shooter.get_meta(
			"stun_left", 0.0)) - 3.0) < 0.01,
		[dealt, hp0, main._player_health.health,
			_fire_total(close_shooter)])
	main.queue_free()

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

func _init() -> void:
	_run()

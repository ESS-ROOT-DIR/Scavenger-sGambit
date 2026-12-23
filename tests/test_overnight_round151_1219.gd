extends SceneTree
## Round one hundred fifty-one (Micheal
## 2026-12-23): Artemis on a new save, Act 2,
## arrows make the noise then fall straight
## to the ground. Bonded rabbits gather at
## her feet and were player aim candidates,
## so snap locked the rabbit 1.8m ahead and
## every arrow dived into it, sticky even
## turning away. Pins: bow tiers fly to
## range Act 1 and Act 2 with a rabbit at
## her feet, rabbit unharmed, stale sticky
## rabbit lock ignored, rival downrange
## still snapped, Mara parity, other
## classes still hunt rabbits by snap.

var failures := 0
var passes := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)

func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)

func clear_shots() -> void:
	for shot in get_nodes_in_group("projectiles"):
		shot.free()

func shoot(main: Node) -> Node3D:
	clear_shots()
	main._attack_cooldown = 0.0
	main._player_attacker._wait = 0.0
	main._try_attack()
	var shots := get_nodes_in_group("projectiles")
	return shots[0] if not shots.is_empty() else null

func flat_speed(shot: Node3D) -> float:
	if shot == null:
		return 0.0
	var vel: Vector3 = shot.get("_velocity")
	return Vector2(vel.x, vel.z).length()

func give(main: Node, path: String) -> void:
	main._abilities.weapons.append(load(path).duplicate())
	main._sync_equipped_weapon()

func first_rabbit(main: Node) -> Node3D:
	for creature in main._creatures:
		if creature.kind == "rabbit" and creature.alive:
			return creature
	return null

func rabbit_at_feet(main: Node) -> Node3D:
	var rabbit := first_rabbit(main)
	var fwd := Vector3(-sin(main._cam_yaw), 0,
		-cos(main._cam_yaw))
	rabbit.global_position = main._player.global_position \
		+ fwd * 1.8
	rabbit.velocity = Vector3.ZERO
	return rabbit

func park_others(main: Node, keep: Node3D) -> void:
	for creature in main._creatures:
		if creature != keep:
			creature.global_position = Vector3(-55, 8, -55)
	for rival in main._rivals:
		rival.global_position = Vector3(55, 8, 55)

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 0
	main._meta.rival_reroll_pending = false
	main._reset_run(false)
	main._start_run("archer")
	finish_transition(main)
	await physics_frame
	give(main, "res://data/weapons/bow.tres")

	# Act 1, bonded rabbit at her feet.
	var rabbit := rabbit_at_feet(main)
	park_others(main, rabbit)
	await physics_frame
	var rabbit_hp: float = rabbit.health_node.health
	var shot := shoot(main)
	check("act1 snap is not the bonded rabbit",
		main._aim_snap_target != rabbit,
		main._aim_snap_target)
	check("act1 arrow flies flat to range",
		flat_speed(shot) > 30.0
		and float(shot.get("_velocity").y) > -1.0,
		shot.get("_velocity") if shot else "no shot")
	var start_x: float = shot.global_position.x
	for i in 12:
		await physics_frame
	check("act1 arrow travelled downrange",
		not is_instance_valid(shot)
		or absf(shot.global_position.x - start_x) > 6.0,
		shot.global_position if is_instance_valid(shot)
		else "gone")
	check("act1 rabbit unharmed",
		rabbit.health_node.health == rabbit_hp,
		[rabbit_hp, rabbit.health_node.health])

	# Act 2 the real way, ironwood tier.
	main._advance_act()
	finish_transition(main)
	await physics_frame
	give(main, "res://data/weapons/ironwood_bow.tres")
	rabbit = rabbit_at_feet(main)
	park_others(main, rabbit)
	await physics_frame
	rabbit_hp = rabbit.health_node.health
	shot = shoot(main)
	check("act2 snap is not the bonded rabbit",
		main._aim_snap_target != rabbit,
		main._aim_snap_target)
	check("act2 ironwood arrow flies flat",
		flat_speed(shot) > 35.0
		and float(shot.get("_velocity").y) > -1.0,
		shot.get("_velocity") if shot else "no shot")
	for i in 12:
		await physics_frame
	check("act2 rabbit unharmed",
		rabbit.health_node.health == rabbit_hp,
		[rabbit_hp, rabbit.health_node.health])

	# Stale sticky lock on the rabbit, camera turned
	# away: the shot goes camera forward, never back
	# down at her feet.
	main._aim_snap_target = rabbit
	park_others(main, rabbit)
	main._cam_yaw += PI
	shot = shoot(main)
	check("stale rabbit lock ignored, shot forward",
		shot != null
		and float(shot.get("_velocity").x) > 30.0,
		shot.get("_velocity") if shot else "no shot")
	main._cam_yaw -= PI

	# Repeater tier, rabbit still at her feet.
	give(main,
		"res://data/weapons/repeater_crossbow.tres")
	rabbit = rabbit_at_feet(main)
	park_others(main, rabbit)
	await physics_frame
	shot = shoot(main)
	check("repeater bolt flies flat past rabbit",
		flat_speed(shot) > 50.0
		and float(shot.get("_velocity").y) > -1.0
		and main._aim_snap_target != rabbit,
		shot.get("_velocity") if shot else "no shot")

	# Rival downrange still wins the snap.
	give(main, "res://data/weapons/bow.tres")
	var mara: Node3D = null
	for rival in main._rivals:
		if rival.rival_name == "Mara":
			mara = rival
	var fwd := Vector3(-sin(main._cam_yaw), 0,
		-cos(main._cam_yaw))
	main._rival_entry("Mara")["disposition"] = "enemy"
	mara.global_position = main._player.global_position \
		+ fwd * 10.0
	rabbit = rabbit_at_feet(main)
	park_others(main, rabbit)
	mara.global_position = main._player.global_position \
		+ fwd * 10.0
	await physics_frame
	shot = shoot(main)
	check("rival downrange snapped over rabbit",
		main._aim_snap_target == mara,
		main._aim_snap_target)
	check("arrow aimed at rival, not ground",
		shot != null
		and float(shot.get("_velocity").y) > -3.0
		and flat_speed(shot) > 30.0,
		shot.get("_velocity") if shot else "no shot")

	# Mara parity: rival foe list never carried
	# rabbits, and still does not.
	var mara_kinds: Array = main._foe_candidates(mara) \
		.map(func(f): return str(f.get("kind")))
	check("mara candidates carry no rabbit",
		"rabbit" not in mara_kinds, mara_kinds)

	# Other classes still hunt rabbits by snap:
	# the exclusion is Artemis bond law only.
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	await physics_frame
	var player_kinds: Array = main._foe_candidates(
		main._player).map(
		func(f): return str(f.get("kind")))
	check("atlas candidates still carry rabbits",
		"rabbit" in player_kinds, player_kinds)

	print("round151: ", passes, " PASS, ",
		failures, " FAIL")
	quit(1 if failures > 0 else 0)

extends SceneTree
## Micheal 2026-12-18: spirits wrong, revert. Simple: player
## kills anything, 2 bats spawn to roost; at the 1-minute-left
## mark the swarm starts and bats come for the player. Plus
## character stuck running in place:
## death disables physics, every start path must restore it.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func roost_bats(main: Node) -> Array:
	var out: Array = []
	for c in main._creatures:
		if is_instance_valid(c) and bool(c.get_meta("kill_roost_bat", false)) and c.alive:
			out.append(c)
	return out

func live(main: Node) -> void:
	main._transition_stage = -1
	main._started = true
	main._revealed = true
	main._panel.visible = false
	paused = false

func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	# Relic stays removed; mechanic is universal, not a relic.
	check("relic pool has no vengeful spirits",
		main._relics.all(func(r: Resource) -> bool: return r.id != "vengeful_spirits")
		and main._relics.size() == 30, main._relics.size())
	main._meta.class_relics = {"shield": ["vengeful_spirits", "blood_pact"]}
	main._meta.drafted_relics = ["vengeful_spirits", "blood_pact"]
	main._meta.kept_relic = {"id": "vengeful_spirits", "upgraded": true}
	main._meta.purge_removed_relics()
	check("purged from all collections",
		"vengeful_spirits" not in main._meta.all_relic_ids()
		and "blood_pact" in main._meta.class_relics["shield"])

	main._start_run("shield")
	main._transition_stage = -1
	main.build_act(0)
	await physics_frame
	live(main)
	main.phase = "day"
	for i in 10:
		await physics_frame
	# Movement positive control.
	var p0: Vector3 = main._player.global_position
	main._touch.stick = Vector2(0, -1)
	for i in 60:
		await physics_frame
	check("player moves on stick",
		p0.distance_to(main._player.global_position) > 2.0,
		p0.distance_to(main._player.global_position))
	main._touch.stick = Vector2.ZERO

	# Player kills a rabbit in day (Act 1: no rats/beasts):
	# exactly 2 bats roost.
	var rat: Node3D = null
	for c in main._creatures:
		if c.kind == "rabbit":
			rat = c
			break
	check("rabbit exists", rat != null)
	rat.global_position = main._player.global_position + Vector3(2, 0, 0)
	rat.health_node.health = 1.0
	rat.health_node.take_hit({"damage": 50.0, "kind": "slash",
		"mode": "melee", "team": "player", "from": main._player})
	await process_frame
	var bats := roost_bats(main)
	check("player kill spawns exactly 2 roost bats", bats.size() == 2, bats.size())
	if bats.size() != 2:
		print("FAILURES ", failures + 1)
		quit(1)
		return
	var bat: Node3D = bats[0]
	check("normal bat, wild team, no ghost",
		bat.kind == "bat" and bat.health_node.team == "wild"
		and not bool(bat.get_meta("vengeful_spirit", false)))
	check("roosting in day: brain off, roost height",
		not bat.brain.enabled
		and is_equal_approx(float(bat.get_meta("flight_height", 0.0)), 5.0)
		and bat.global_position.y > main._terrain.height_at(
			bat.global_position.x, bat.global_position.z) + 4.0,
		[bat.brain.enabled, bat.global_position.y])
	# Day tick: still roosting, does not come for player.
	bat.global_position = main._player.global_position + Vector3(10, 5, 0)
	var day_d: float = bat.global_position.distance_to(main._player.global_position)
	for i in 30:
		await physics_frame
	check("day bat stays roosting",
		not bat.brain.enabled
		and bat.global_position.distance_to(main._player.global_position) > day_d - 1.0,
		bat.global_position.distance_to(main._player.global_position))
	# 61 s left, already dusk: still roosting, swarm not started.
	main.elapsed = RunConfig.act_length(main.act) - 61.0
	for i in 30:
		await physics_frame
	check("61s left bat still roosts in dusk",
		not bat.brain.enabled and not main._bat_swarm_active(),
		[bat.brain.enabled, main.elapsed])
	# 1 minute left: swarm starts, bat comes for the player.
	main.elapsed = RunConfig.act_length(main.act) - 60.0
	var night_d: float = bat.global_position.distance_to(main._player.global_position)
	for i in 90:
		await physics_frame
	check("swarm bat hunts player at 1 minute left",
		bat.brain.enabled
		and bat.global_position.distance_to(main._player.global_position) < night_d - 2.0,
		[night_d, bat.global_position.distance_to(main._player.global_position)])
	main.elapsed = 0.0
	# Killing a bat spawns nothing: vengeful bats cannot
	# spawn vengeful bats. Normal drops still land.
	var meat_before: int = main._bag.count("meat")
	bat.health_node.health = 1.0
	bat.health_node.take_hit({"damage": 999.0, "kind": "slash",
		"mode": "melee", "team": "player", "from": main._player})
	await process_frame
	check("bat kill spawns no roost bats", roost_bats(main).size() == 1,
		roost_bats(main).size())
	check("bat normal drops, not XP only", main._bag.count("meat") == meat_before + 1,
		[meat_before, main._bag.count("meat")])
	# Rival kill also spawns 2.
	var rival: Node3D = main._rivals[0]
	rival.global_position = main._player.global_position + Vector3(3, 0, 0)
	rival.health_node.health = 1.0
	rival.health_node.take_hit({"damage": 9999.0, "kind": "slash",
		"mode": "melee", "team": "player", "from": main._player})
	await process_frame
	check("rival kill spawns 2 roost bats", roost_bats(main).size() == 3,
		roost_bats(main).size())
	# Double death emit, same life: no second bats, no
	# second kill credit (Zephyr/Artemis, Micheal).
	var kills_before: int = main._stats["kills"]
	rival.health_node.died.emit()
	await process_frame
	check("double death spawns no more bats",
		roost_bats(main).size() == 3, roost_bats(main).size())
	check("double death pays no second kill",
		main._stats["kills"] == kills_before,
		[kills_before, main._stats["kills"]])
	# Lag cap: spawned roost bats bounded.
	for i in 12:
		main._spawn_roost_bats(main._player.global_position)
	check("roost bats capped for lag",
		roost_bats(main).size() == main.MAX_ROOST_BATS
		and main._spawn_roost_bats(main._player.global_position).is_empty(),
		roost_bats(main).size())

	# Death while running: no stale velocity, physics off.
	main._touch.stick = Vector2(0, -1)
	for i in 10:
		await physics_frame
	# Present a clean live player: a stale run_over/dying flag
	# makes the death handler early-return before zeroing.
	live(main)
	main._run_over = false
	main._player_dying = false
	main._player_health.invulnerable = false
	main._player_health.dodge_chance = 0.0
	main._player_health.shield = 0.0
	main._player_health.overheal = 0.0
	main._player_health.health = 1.0
	main._player_health.take_hit({"damage": 9999.0, "kind": "slash",
		"mode": "melee", "team": "enemy", "from": main._rivals[1]})
	# Died signal is synchronous; check now, before an
	# intervening frame lets a corpse knockback land.
	check("death zeroes velocity and input",
		main._player.velocity == Vector3.ZERO
		and main._player.move_input == Vector2.ZERO
		and not main._player.is_physics_processing(),
		[main._player.velocity, main._player.move_input])
	for i in 90:
		await process_frame
	# Direct start after death, no _reset_run: the stuck path.
	main._start_run("shield")
	main._transition_stage = -1
	main.build_act(0)
	await physics_frame
	live(main)
	for i in 10:
		await physics_frame
	var p1: Vector3 = main._player.global_position
	main._touch.stick = Vector2(0, -1)
	for i in 60:
		await physics_frame
	check("start after death moves again",
		main._player.is_physics_processing()
		and p1.distance_to(main._player.global_position) > 2.0,
		[main._player.is_physics_processing(),
			p1.distance_to(main._player.global_position)])
	# Watchdog: physics killed mid-run, stick held, recovers.
	# Exact live state first: a death/panel/dash/climb flag
	# or a stale slide collision (wall_block) legitimately
	# suppresses the watchdog, and seeded spawn layout
	# decides those, so the fixed 120-frame wait flaked.
	main._touch.stick = Vector2.ZERO
	live(main)
	main._run_over = false
	main._player_dying = false
	main._player_health.invulnerable = true
	main._player.dashing = false
	main._player.leap_active = false
	main._player.climbing = false
	main._player.global_position = main._terrain.ground_position(36.0, 0.0, 0.35)
	main._player.velocity = Vector3.ZERO
	for i in 10:
		await physics_frame
	# Lift clear of any wall/node contact, then kill
	# physics: no displacement, no legitimate wall block.
	main._player.global_position += Vector3(0, 1.0, 0)
	main._player.velocity = Vector3.ZERO
	for i in 2:
		await physics_frame
	main.set_meta("stuck_anchor", main._player.global_position)
	main.set_meta("stuck_left", 0.8)
	main._touch.stick = Vector2(0, -1)
	main._player.set_physics_process(false)
	main._player.velocity = Vector3(-5, 0, 0)
	for i in 240:
		await process_frame
		if int(main.get_meta("stuck_recoveries", 0)) >= 1:
			break
	check("watchdog recovers stuck body",
		main._player.is_physics_processing()
		and int(main.get_meta("stuck_recoveries", 0)) >= 1,
		[main._player.is_physics_processing(),
			main.get_meta("stuck_recoveries", 0)])
	var p2: Vector3 = main._player.global_position
	for i in 60:
		await physics_frame
	check("recovered body moves",
		p2.distance_to(main._player.global_position) > 1.0,
		p2.distance_to(main._player.global_position))
	print("FAILURES ", failures)
	quit(1 if failures else 0)

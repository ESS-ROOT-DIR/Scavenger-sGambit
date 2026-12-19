extends SceneTree
## Endgame timing (Micheal 2026-12-18): bats start the swarm
## at the 1-minute-left mark and rivals begin to favor the
## center at the same mark. Phase alone starts neither: an
## eclipse act roosts and farms until the clock says so.
## Run: godot --headless --fixed-fps 60 -s tests/test_endgame_swarm_center.gd

const Brain := preload("res://addons/ai/brain.gd")

var failures := 0
var checks := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	checks += 1
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func live(main: Node) -> void:
	main._transition_stage = -1
	main._started = true
	main._revealed = true
	main._panel.visible = false
	paused = false

func wild_bats(main: Node) -> Array:
	var out: Array = []
	for c in main._creatures:
		if is_instance_valid(c) and c.kind == "bat" and c.alive \
				and not bool(c.get_meta("summoned", false)):
			out.append(c)
	return out

func _init() -> void:
	# Pure clock: every act flips at exactly 60 s left.
	for a in [0, 1, 2, 3]:
		var length := RunConfig.act_length(a)
		check("act %d endgame boundary 61/60s left" % (a + 1),
			not RunConfig.endgame_active(a, length - 61.0)
			and RunConfig.endgame_active(a, length - 60.0)
			and is_equal_approx(RunConfig.time_left(a, length - 60.0), 60.0))
	check("center favor begins gentle at 60s, zero before",
		Brain.portal_weight(61.0) == 0.0
		and is_equal_approx(Brain.portal_weight(60.0), 45.0)
		and Brain.portal_weight(45.0) > Brain.portal_weight(60.0)
		and Brain.portal_weight(15.0) > Brain.portal_weight(30.0))

	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._start_run("shield")
	main._transition_stage = -1
	main.build_act(0)
	await physics_frame
	live(main)
	var bats := wild_bats(main)
	check("wild bats exist to swarm", bats.size() > 0, bats.size())
	if bats.is_empty():
		# Guard bats[0]: a batless act is a clean FAIL
		# with the summary line, never a crash that
		# masks the count.
		print("endgame swarm/center pin: %d PASS %d FAIL"
			% [checks - failures, failures])
		quit(1)
		return
	var bat: Node3D = bats[0]
	bat.global_position = main._player.global_position + Vector3(10, 5, 0)

	# 61 s left (dusk in Act 1): roosting, no center favor.
	main.elapsed = RunConfig.act_length(main.act) - 61.0
	main._tick_rivals(0.016)
	for i in 30:
		await physics_frame
	check("61s left: swarm off, bats roost in dusk",
		not main._bat_swarm_active()
		and wild_bats(main).all(func(b: Node3D) -> bool:
			return not b.brain.enabled)
		and is_equal_approx(float(bat.get_meta("flight_height", 0.0)), 5.0),
		[main.phase, bat.brain.enabled])
	check("61s left: rivals do not favor center yet",
		main._rivals.all(func(r: Node3D) -> bool:
			return r.brain.u_portal == 0.0),
		main._rivals.map(func(r: Node3D) -> float: return r.brain.u_portal))

	# Summoned player bat is not swarm-gated.
	main._spawn_summon(main._player.global_position + Vector3(3, 0, 0))
	await physics_frame
	var summoned: Node3D = null
	for c in main._creatures:
		if bool(c.get_meta("summoned", false)):
			summoned = c
	check("summoned bat hunts before the swarm",
		summoned != null and summoned.brain.enabled)

	# 1 minute left: swarm on, every rival favors center.
	main.elapsed = RunConfig.act_length(main.act) - 60.0
	main._tick_rivals(0.016)
	var weights: Array = main._rivals.map(
		func(r: Node3D) -> float: return r.brain.u_portal)
	check("60s left: every rival begins to favor center",
		weights.min() > 0.0 and weights.max() > 60.0
		and main._rivals.all(func(r: Node3D) -> bool:
			return r.brain.portal_pos == Vector3.ZERO),
		weights)
	bat.global_position = main._player.global_position + Vector3(10, 5, 0)
	var start_d: float = bat.global_position.distance_to(
		main._player.global_position)
	for i in 90:
		await physics_frame
	check("60s left: swarm on, wild bats hunt player",
		main._bat_swarm_active()
		and wild_bats(main).all(func(b: Node3D) -> bool:
			return b.brain.enabled)
		and bat.global_position.distance_to(main._player.global_position)
			< start_d - 2.0,
		[start_d, bat.global_position.distance_to(main._player.global_position)])

	# Eclipse from second zero still waits for the clock.
	main.build_act(3)
	await physics_frame
	live(main)
	main.elapsed = 0.0
	main._tick_rivals(0.016)
	for i in 10:
		await physics_frame
	check("eclipse act start: no swarm, no center favor",
		main.phase == "eclipse" and not main._bat_swarm_active()
		and wild_bats(main).all(func(b: Node3D) -> bool:
			return not b.brain.enabled)
		and main._rivals.all(func(r: Node3D) -> bool:
			return r.brain.u_portal == 0.0),
		[main.phase, main.elapsed])
	print("endgame swarm/center pin: %d PASS %d FAIL"
		% [checks - failures, failures])
	quit(1 if failures > 0 else 0)

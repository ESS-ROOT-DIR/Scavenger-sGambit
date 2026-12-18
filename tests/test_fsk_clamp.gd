extends SceneTree
## Wukong FSK flight clamp: map bound, terrain-height cap,
## structure obstacles stop the flight and land there.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 0
	main._meta.kept_relics_by_class = {}
	main._reset_run(false)
	main._start_run("monk")
	finish_transition(main)
	main._level = 5
	main._recompute_stats(false)
	var ground := float(main._terrain.height_at(0.0, 0.0))
	# Map clamp: flight past the rim stops at MAP_BOUND, blocked.
	var out: Dictionary = main._clamp_monk_kick_flight(
		Vector3(50, ground + 0.5, 0), Vector3(80, ground + 0.5, 0))
	check("map clamp x bound blocked",
		out["pos"].x == main.MAP_BOUND and bool(out["blocked"]), out)
	out = main._clamp_monk_kick_flight(
		Vector3(0, ground + 0.5, -50), Vector3(0, ground + 0.5, -80))
	check("map clamp z bound blocked",
		out["pos"].z == -main.MAP_BOUND and bool(out["blocked"]), out)
	# Height clamp: sky launch capped low over terrain, sink floored.
	out = main._clamp_monk_kick_flight(
		Vector3(0, ground + 9.0, 0), Vector3(3, ground + 9.0, 0))
	check("height cap over terrain",
		is_equal_approx(out["pos"].y,
			main._terrain.height_at(3.0, 0.0)
			+ main.MONK_KICK_MAX_HEIGHT) and not bool(out["blocked"]),
		out)
	out = main._clamp_monk_kick_flight(
		Vector3(0, ground - 5.0, 0), Vector3(3, ground - 5.0, 0))
	check("height floor over terrain",
		is_equal_approx(out["pos"].y,
			main._terrain.height_at(3.0, 0.0) + 0.1), out)
	# Obstacle: entering a structure circle stops at its edge.
	main._structure_anchors = [Vector2(10, 0)]
	out = main._clamp_monk_kick_flight(
		Vector3(0, ground + 0.5, 0), Vector3(10, ground + 0.5, 0))
	check("obstacle stops at edge blocked",
		is_equal_approx(out["pos"].x,
			10.0 - main.MONK_KICK_OBSTACLE_RADIUS)
		and bool(out["blocked"]), out)
	# Control: flight beside the obstacle passes unblocked.
	out = main._clamp_monk_kick_flight(
		Vector3(0, ground + 0.5, 8), Vector3(10, ground + 0.5, 8))
	check("obstacle clear lane passes",
		out["pos"].x == 10.0 and not bool(out["blocked"]), out)
	# Control: starting inside a circle does not trap the kick.
	out = main._clamp_monk_kick_flight(
		Vector3(10, ground + 0.5, 0), Vector3(16, ground + 0.5, 0))
	check("starting inside obstacle not trapped",
		out["pos"].x == 16.0 and not bool(out["blocked"]), out)
	# Live tick: blocked flight lands there, AoE fires, pending ends.
	var foe: Node3D = main._rivals[0]
	foe.health_node.team = "rival"
	foe.health_node.max_health = 200.0
	foe.health_node.health = 200.0
	main._player.global_position = Vector3(80, ground + 9.0, 0)
	foe.global_position = Vector3(main.MAP_BOUND + 2.0,
		ground + 0.5, 0)
	main.set_meta("monk_kick_from", Vector3(50, ground + 0.5, 0))
	main.set_meta("monk_dash_landing", 0.45)
	main._tick_monk_landing(0.016)
	check("live blocked flight clamps lands aoe",
		main._player.global_position.x == main.MAP_BOUND
		and main._player.global_position.y
			<= float(main._terrain.height_at(
				main._player.global_position.x,
				main._player.global_position.z))
			+ main.MONK_KICK_MAX_HEIGHT + 0.01
		and float(main.get_meta("monk_dash_landing")) == 0.0
		and foe.health_node.health < 200.0,
		[main._player.global_position, foe.health_node.health])
	print("failures: ", failures)
	quit(1 if failures else 0)

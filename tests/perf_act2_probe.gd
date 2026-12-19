extends SceneTree
## Act1 -> transition -> Act2 frame-time profile (CPU, headless).
## godot --headless --fixed-fps 60 -s tests/perf_act2_probe.gd

func _count(node: Node, acc: Dictionary) -> void:
	acc["_total"] = int(acc.get("_total", 0)) + 1
	if node is MeshInstance3D and (node as Node3D).is_visible_in_tree():
		acc["_mesh_vis"] = int(acc.get("_mesh_vis", 0)) + 1
	if node is GPUParticles3D:
		acc["_particles"] = int(acc.get("_particles", 0)) + 1
		acc["_particle_amount"] = int(acc.get("_particle_amount", 0)) + (node as GPUParticles3D).amount
	for c in node.get_children():
		_count(c, acc)

func _snap(main: Node, tag: String) -> void:
	var acc := {}
	_count(main, acc)
	print("SNAP ", tag, " total=", acc["_total"], " mesh_vis=", acc.get("_mesh_vis", 0),
		" particles=", acc.get("_particles", 0), "/", acc.get("_particle_amount", 0),
		" creatures=", main._creatures.size(), " rivals=", main._rivals.size(),
		" nodes=", main._nodes.size(), " popups=", main._popups.size(),
		" vfx=", main._ensure_vfx_pool().stats()["live_ring"], " xp=", main._xp_orbs.size(),
		" gems=", main._gem_drops.size(), " zones=", main._class_zones.size(),
		" traps=", main._traps.size(), " orbitals=", main._orbitals.size(),
		" burst=", main._ensure_vfx_pool().stats()["live_burst"], " beam=", main._beam_pool.size(),
		" pending=", main._pending_hits.size(),
		" proj_grp=", get_nodes_in_group("projectiles").size(),
		" targets=", get_nodes_in_group("targets").size(),
		" collectors=", get_nodes_in_group("collectors").size(),
		" pickups=", get_nodes_in_group("pickups").size(),
		" orphans=", Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		" objects=", Performance.get_monitor(Performance.OBJECT_COUNT))

func _run_frames(main: Node, frames: int, tag: String) -> void:
	var times: Array = []
	var worst := 0
	var worst_at := -1
	for f in frames:
		if f % 600 == 0:
			main._player_health.health = main._max_health
		var t0 := Time.get_ticks_usec()
		await physics_frame
		await process_frame
		var dt := Time.get_ticks_usec() - t0
		times.append(dt)
		if dt > worst:
			worst = dt
			worst_at = f
	times.sort()
	var sum := 0
	for t in times: sum += int(t)
	print("FRAMES ", tag, " n=", frames,
		" avg_ms=%.2f" % (sum / 1000.0 / frames),
		" p50_ms=%.2f" % (int(times[frames / 2]) / 1000.0),
		" p95_ms=%.2f" % (int(times[int(frames * 0.95)]) / 1000.0),
		" p99_ms=%.2f" % (int(times[int(frames * 0.99)]) / 1000.0),
		" worst_ms=%.2f" % (worst / 1000.0), " worst_at=", worst_at,
		" elapsed=%.1f" % main.elapsed)

func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.drafted_relics = []
	main._meta.kept_relic = {}
	main._meta.class_relics = {}
	main._reset_run(false)
	main._transition_stage = -1
	main._transition_left = 0.0
	var t0 := Time.get_ticks_msec()
	main.build_act(0)
	print("BUILD act1 ms=", Time.get_ticks_msec() - t0)
	main._started = true
	main._revealed = true
	main._panel.visible = false
	main._panel_id = ""
	paused = false
	await physics_frame
	_snap(main, "act1 start")
	await _run_frames(main, 1800, "act1 0-30s")
	_snap(main, "act1 30s")
	await _run_frames(main, 1800, "act1 30-60s")
	_snap(main, "act1 60s")
	# Real transition path to Act 2.
	main._begin_act_transition(1)
	var step_times := {}
	var guard := 0
	while main._transition_stage >= 0 and guard < 2000:
		var step := str(main._transition_queue[0]) if not main._transition_queue.is_empty() else "wait"
		var s0 := Time.get_ticks_usec()
		await physics_frame
		await process_frame
		var dt := Time.get_ticks_usec() - s0
		step_times[step] = maxi(int(step_times.get(step, 0)), dt)
		guard += 1
	for k in step_times:
		print("TRANSITION step ", k, " worst_frame_ms=%.2f" % (int(step_times[k]) / 1000.0))
	print("TRANSITION frames=", guard, " revealed=", main._revealed, " act=", main.act)
	_snap(main, "act2 start")
	await _run_frames(main, 600, "act2 0-10s")
	_snap(main, "act2 10s")
	await _run_frames(main, 1800, "act2 10-40s")
	_snap(main, "act2 40s")
	await _run_frames(main, 1800, "act2 40-70s")
	_snap(main, "act2 70s")
	quit(0)

extends SceneTree
## Act1 growth profile: counts by class + main arrays over frames.

func _count(node: Node, acc: Dictionary) -> void:
	var cls := node.get_class()
	acc[cls] = int(acc.get(cls, 0)) + 1
	acc["_total"] = int(acc.get("_total", 0)) + 1
	if node is MeshInstance3D:
		acc["_mesh_visible"] = int(acc.get("_mesh_visible", 0)) + (1 if (node as Node3D).visible else 0)
	for c in node.get_children():
		_count(c, acc)

func _snap(main: Node, tag: String) -> void:
	var acc := {}
	_count(main, acc)
	var keys := acc.keys()
	keys.sort_custom(func(a, b): return int(acc[a]) > int(acc[b]))
	var top: Array = []
	for k in keys.slice(0, 14):
		top.append("%s=%d" % [k, int(acc[k])])
	print("SNAP ", tag, " total=", acc["_total"], " ", " ".join(top))
	print("  arrays popups=", main._popups.size(), " vfx=", main._ensure_vfx_pool().stats()["live_ring"],
		" xp=", main._xp_orbs.size(), " gems=", main._gem_drops.size(),
		" creatures=", main._creatures.size(), " rivals=", main._rivals.size(),
		" nodes=", main._nodes.size(), " zones=", main._class_zones.size(),
		" traps=", main._traps.size(), " orbitals=", main._orbitals.size(),
		" burst_pool=", main._ensure_vfx_pool().stats()["live_burst"], " beam_pool=", main._beam_pool.size(),
		" pending_hits=", main._pending_hits.size(),
		" projectiles_grp=", get_nodes_in_group("projectiles").size(),
		" targets_grp=", get_nodes_in_group("targets").size())
	print("  perf objects=", Performance.get_monitor(Performance.OBJECT_COUNT),
		" nodes=", Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		" orphans=", Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		" draw_calls=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		" prims=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))

func _breakdown(main: Node) -> void:
	var by_root := {}
	var mats := {}
	var meshes := {}
	var shadow := 0
	var stack: Array = [main]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var path := str(main.get_path_to(mi))
			var root_name := path.split("/")[0]
			by_root[root_name] = int(by_root.get(root_name, 0)) + 1
			if mi.material_override: mats[mi.material_override.get_instance_id()] = true
			if mi.mesh: meshes[mi.mesh.get_instance_id()] = true
			if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: shadow += 1
	var keys := by_root.keys()
	keys.sort_custom(func(a, b): return int(by_root[a]) > int(by_root[b]))
	for k in keys:
		print("  meshes under ", k, " = ", by_root[k])
	print("  unique materials=", mats.size(), " unique meshes=", meshes.size(), " shadow casters=", shadow)

func _init() -> void:
	var scene: PackedScene = load("res://game/main.tscn")
	var main: Node = scene.instantiate()
	root.add_child(main)
	await process_frame
	main._meta.drafted_relics = []
	main._meta.kept_relic = {}
	main._meta.class_relics = {}
	main._reset_run(false)
	main._transition_stage = -1
	main._transition_left = 0.0
	main.build_act(0)
	main._started = true
	main._revealed = true
	main._panel.visible = false
	main._panel_id = ""
	paused = false
	await physics_frame
	_snap(main, "f0")
	_breakdown(main)
	var frames := 18000
	if OS.get_cmdline_user_args().size() > 0:
		frames = int(OS.get_cmdline_user_args()[0])
	var t0 := Time.get_ticks_msec()
	for f in frames:
		# Keep player alive and in the fight: park near shrine, heal.
		if f % 600 == 0:
			main._player_health.health = main._max_health
			main._player.global_position = Vector3(6, main._player.global_position.y, 6)
		await physics_frame
		if (f + 1) % 3600 == 0:
			_snap(main, "f%d wall_ms=%d elapsed=%.1f" % [f + 1, Time.get_ticks_msec() - t0, main.elapsed])
	_snap(main, "end wall_ms=%d" % (Time.get_ticks_msec() - t0))
	quit(0)

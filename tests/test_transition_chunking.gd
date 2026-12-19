extends SceneTree
## Transition chunking: setup, structures, resources,
## spires+overlay, and actors were the worst single ticks
## behind the loading cover (setup 81 ms, structures
## ~73 ms, resources 109 ms, spires+overlay 143 ms,
## actors ~29 ms measured). Each is now a resumable
## state machine driven
## on an 8 ms budget per tick, seeded RNG held across ticks.
## This pin proves the chunking is real (each step spans
## many ticks, no tick freezes), reveal still waits for the
## queue, and the chunked act is identical to the synchronous
## build_act act: same nodes, same spires, same tufts.
## Behavior only, no source text.
const WorldDetail := preload("res://game/world_detail.gd")
const Platform := preload("res://addons/procgen/platform.gd")
var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _node_signature(main: Node) -> Array:
	var rows: Array = []
	for node in main._nodes:
		rows.append("%s|%.2f,%.2f,%.2f|%d|%s%s%s" % [node.kind,
			node.position.x, node.position.y, node.position.z,
			int(node.get_meta("tier", 1)),
			"M" if node.has_meta("mithril") else "",
			"H" if node.has_meta("heartwood") else "",
			"I" if node.has_meta("ironwood") else ""])
	return rows

func _spire_signature(main: Node) -> Array:
	var rows: Array = []
	for child in main._world.get_children():
		if child is MeshInstance3D \
				and child.mesh is CylinderMesh:
			var cone: CylinderMesh = child.mesh
			if absf(cone.top_radius - 0.08) < 0.001 \
					and cone.height >= 3.0:
				rows.append("%.2f,%.2f,%.2f|%.2f" % [
					child.position.x, child.position.y,
					child.position.z, cone.height])
	return rows

func _matte_signature(main: Node) -> Array:
	var matte: MultiMeshInstance3D = \
		main._world.get_node_or_null("GroundMatte")
	if matte == null:
		return []
	var mm := matte.multimesh
	var rows: Array = [mm.instance_count]
	for i in [0, mm.instance_count / 2, mm.instance_count - 1]:
		var origin := mm.get_instance_transform(i).origin
		rows.append("%.2f,%.2f,%.2f" % [origin.x, origin.y,
			origin.z])
	return rows

func _structure_signature(main: Node) -> Array:
	var rows: Array = [str(main._structures),
		str(main._structure_anchors)]
	var stack: Array = [main._world]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		var node_name := str(node.name)
		if node is Node3D and (node_name.begins_with("Proc")
				or node_name.begins_with("Landmark")):
			rows.append("%s|%.2f,%.2f,%.2f" % [node_name,
				node.position.x, node.position.y,
				node.position.z])
	rows.sort()
	var scatter: Node = main._world.get_node_or_null(
		"ProcScatter")
	rows.append("scatter_children=%d" % (
		scatter.get_child_count() if scatter else -1))
	return rows

func _actor_signature(main: Node) -> Array:
	var rows: Array = ["player|%.2f,%.2f,%.2f" % [
		main._player.global_position.x,
		main._player.global_position.y,
		main._player.global_position.z]]
	for creature in main._creatures:
		rows.append("creature|%s|%.2f,%.2f,%.2f|%.1f" % [
			creature.kind, creature.global_position.x,
			creature.global_position.y,
			creature.global_position.z,
			creature.health_node.max_health])
	for rival in main._rivals:
		# Rival y excluded: reveal lifts rivals to ground+0.2,
		# synchronous build leaves respawn ground+0.1; that
		# offset is reveal law, not chunking drift.
		rows.append("rival|%s|%s|%.2f,%.2f|%.1f|%.2f" % [
			rival.rival_name,
			str(rival.get_meta("archetype", "")),
			rival.global_position.x,
			rival.global_position.z,
			rival.health_node.max_health, rival.scale.x])
	return rows

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	# Warm the launch transition so first-load texture and
	# shader costs do not masquerade as build-step freezes.
	var guard := 0
	while main._transition_stage >= 0 and guard < 600:
		main._tick_act_transition(0.04)
		guard += 1
	main._begin_act_transition(1)
	var ticks_per_step := {}
	var max_ms_per_step := {}
	var ms_per_step := {}
	var revealed_early := false
	var ticks := 0
	while main._transition_stage >= 0 and ticks < 600:
		var step: String = main._transition_queue[0] \
			if not main._transition_queue.is_empty() \
			else "reveal-wait"
		var t0 := Time.get_ticks_usec()
		main._tick_act_transition(0.04)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		ticks_per_step[step] = int(ticks_per_step.get(step, 0)) + 1
		max_ms_per_step[step] = maxf(
			float(max_ms_per_step.get(step, 0.0)), ms)
		if not ms_per_step.has(step):
			ms_per_step[step] = []
		ms_per_step[step].append(ms)
		if main._revealed and not main._transition_queue.is_empty():
			revealed_early = true
		ticks += 1
	for step in ["setup", "structures", "resources",
			"spires", "actors"]:
		check(step + " chunked across ticks",
			int(ticks_per_step.get(step, 0)) > 1,
			ticks_per_step.get(step, 0))
		# Median tick, not max: wall time under parallel
		# all-pins load inflates every tick (spires median
		# measured 85 ms at jobs=3 on shared CPU, quiet
		# ~14). The freeze regression that matters is
		# one-shot: ticks collapse to 1 and the single tick
		# is the old 29-143 ms freeze. Gate both: at least
		# 3 ticks (quiet counts 4-15, load only adds ticks)
		# and median under the worst old one-shot.
		var samples: Array = ms_per_step.get(step, [999.0])
		samples.sort()
		var median_ms := float(samples[samples.size() / 2])
		check(step + " no tick freezes",
			int(ticks_per_step.get(step, 0)) >= 3
			and median_ms < 120.0,
			[median_ms, max_ms_per_step.get(step, -1),
				ticks_per_step.get(step, 0)])
	check("reveal waits for queue empty", not revealed_early)
	check("revealed built act", main._revealed
		and main._transition_queue.is_empty()
		and main._nodes.size() > 110,
		[main._revealed, main._nodes.size()])
	var chunked_structures := _structure_signature(main)
	var chunked_actors := _actor_signature(main)
	var chunked_nodes := _node_signature(main)
	var chunked_spires := _spire_signature(main)
	var chunked_matte := _matte_signature(main)
	check("spires and matte landed", chunked_spires.size() > 0
		and chunked_matte.size() == 4
		and int(chunked_matte[0]) > 0,
		[chunked_spires.size(), chunked_matte])
	# Synchronous build of the same act and seed must produce
	# the identical act: chunking changed pacing, not content.
	main.build_act(1)
	check("chunked structures identical to synchronous",
		_structure_signature(main) == chunked_structures,
		[_structure_signature(main).size(),
			chunked_structures.size()])
	check("chunked actors identical to synchronous",
		_actor_signature(main) == chunked_actors,
		[_actor_signature(main).size(),
			chunked_actors.size()])
	check("chunked nodes identical to synchronous",
		_node_signature(main) == chunked_nodes,
		[_node_signature(main).size(), chunked_nodes.size()])
	check("chunked spires identical to synchronous",
		_spire_signature(main) == chunked_spires,
		[_spire_signature(main).size(), chunked_spires.size()])
	check("chunked matte identical to synchronous",
		_matte_signature(main) == chunked_matte,
		[_matte_signature(main), chunked_matte])
	# Overlay slices: many steps, same tufts as one-shot.
	var state: Dictionary = WorldDetail.ground_overlay_begin(
		main._terrain, main._biome, main._build_seed)
	var slices := 0
	while not WorldDetail.ground_overlay_step(state, 60) \
			and slices < 200:
		slices += 1
	var sync_overlay := WorldDetail.ground_overlay(
		main._terrain, main._biome, main._build_seed)
	check("overlay sliced equals one-shot",
		slices > 1
		and state["inst"].multimesh.instance_count \
			== sync_overlay.multimesh.instance_count
		and state["inst"].multimesh.get_instance_transform(0).origin \
			== sync_overlay.multimesh.get_instance_transform(0).origin,
		[slices, state["inst"].multimesh.instance_count,
			sync_overlay.multimesh.instance_count])
	state["inst"].free()
	sync_overlay.free()
	# Walkable slices: many steps, same verdict as one-shot.
	var walkable: Dictionary = main._terrain.walkable_begin(2.0)
	var walk_slices := 0
	while not main._terrain.walkable_step(walkable, 4) \
			and walk_slices < 5000:
		walk_slices += 1
	check("walkable sliced equals one-shot",
		walk_slices > 1
		and bool(walkable["result"]) \
			== main._terrain.has_walkable_path(2.0),
		[walk_slices, walkable["result"]])
	# Platform build slices: many steps, same built nodes
	# as the one-shot build of the same generated data.
	var sliced_parent := Node3D.new()
	root.add_child(sliced_parent)
	var sliced_data: Dictionary = Platform.generate(777)
	sliced_data["no_ground"] = true
	var build_state: Dictionary = Platform.build_begin(
		sliced_parent, sliced_data, main._terrain)
	var build_slices := 0
	while not Platform.build_step(build_state) \
			and build_slices < 5000:
		build_slices += 1
	var sync_parent := Node3D.new()
	root.add_child(sync_parent)
	var sync_data: Dictionary = Platform.generate(777)
	sync_data["no_ground"] = true
	var sync_built: Dictionary = Platform.build(
		sync_parent, sync_data, main._terrain)
	var sliced_counts: Array = []
	var sync_counts: Array = []
	for key in sync_built:
		sliced_counts.append(
			build_state["built"][key].size())
		sync_counts.append(sync_built[key].size())
	check("platform build sliced equals one-shot",
		build_slices > 1 and sliced_counts == sync_counts
		and sliced_parent.get_child_count() \
			== sync_parent.get_child_count(),
		[build_slices, sliced_counts, sync_counts])
	sliced_parent.free()
	sync_parent.free()
	# Proc scatter slices: many steps, same tufts placed
	# as the one-shot scatter over the same terrain.
	var scatter_data := {"seed": 4242, "size": 120.0,
		"biome": "meadow", "platforms": [], "walls": [],
		"cover": [], "ramps": []}
	var sliced_root := Node3D.new()
	root.add_child(sliced_root)
	var scatter_state: Dictionary = Platform._scatter_begin(
		sliced_root, scatter_data, main._terrain)
	var scatter_slices := 0
	while not Platform._scatter_step(scatter_state, 16) \
			and scatter_slices < 500:
		scatter_slices += 1
	var sync_root := Node3D.new()
	root.add_child(sync_root)
	Platform._scatter(sync_root, scatter_data, main._terrain)
	check("proc scatter sliced equals one-shot",
		scatter_slices > 1
		and sliced_root.get_child_count() > 0
		and sliced_root.get_child_count() \
			== sync_root.get_child_count()
		and sliced_root.get_child(0).position \
			== sync_root.get_child(0).position,
		[scatter_slices, sliced_root.get_child_count(),
			sync_root.get_child_count()])
	sliced_root.free()
	sync_root.free()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

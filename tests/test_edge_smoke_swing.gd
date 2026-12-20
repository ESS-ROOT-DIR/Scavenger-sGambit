extends SceneTree
## Hero gym edge smoke ported to Scavenger borders, and
## resource swing animations verified on the live main path:
## arm swing (LimbAnim play_farm) plus swing indicator arc
## on grasses. Micheal 2026-12-18.
## Run: godot --headless --fixed-fps 60 -s tests/test_edge_smoke_swing.gd
var _pass := 0
var _fail := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	if ok:
		_pass += 1
		print("PASS ", name)
	else:
		_fail += 1
		print("FAIL ", name, " ", detail)

func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	for i in 600:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	await process_frame
	# Edge smoke: four rising streams past the rim.
	check("four edge smoke streams", main._edge_smoke.size() == 4,
		main._edge_smoke.size())
	var positions: Array = []
	for p in main._edge_smoke:
		positions.append(p.position)
	check("streams at +-60.5 rim",
		Vector3(0, 0.4, -60.5) in positions
		and Vector3(60.5, 0.4, 0) in positions
		and Vector3(0, 0.4, 60.5) in positions
		and Vector3(-60.5, 0.4, 0) in positions, positions)
	if main._edge_smoke.size() == 4:
		var p0: GPUParticles3D = main._edge_smoke[0]
		var pm: ParticleProcessMaterial = p0.process_material
		check("hero amount/lifetime", p0.amount == 340
			and is_equal_approx(p0.lifetime, 3.2)
			and is_equal_approx(p0.preprocess, 3.2), p0.amount)
		check("rising, no gravity", pm.direction.y > 0.99
			and pm.gravity.length() < 0.01
			and pm.initial_velocity_min >= 0.89
			and pm.initial_velocity_max <= 1.51,
			[pm.direction, pm.gravity,
				pm.initial_velocity_min, pm.initial_velocity_max])
		check("emission spans the side",
			pm.emission_box_extents.x >= 60.0, pm.emission_box_extents)
		check("puff quad billboard alpha",
			p0.draw_pass_1 is QuadMesh
			and (p0.draw_pass_1.material as StandardMaterial3D).albedo_texture != null
			and (p0.draw_pass_1.material as StandardMaterial3D).billboard_mode \
				== BaseMaterial3D.BILLBOARD_ENABLED)
		check("far sides culled for lag",
			p0.visibility_range_end > 0.0
			and p0.visibility_range_end <= 60.0, p0.visibility_range_end)
		check("emitting in world", p0.emitting
			and p0.get_parent() == main._world)
	# Rebuild next act: still exactly four, no duplicates/leaks.
	main.build_act(1)
	await process_frame
	var in_world := 0
	for child in main._world.get_children():
		if str(child.name).begins_with("EdgeSmoke"):
			in_world += 1
	check("act rebuild keeps four streams",
		main._edge_smoke.size() == 4 and in_world == 4, in_world)
	# Swing animations on resources, live path: put a grasses
	# node in front of the player and auto-farm it.
	main._started = true
	main._revealed = true
	main._run_over = false
	var herb: Node3D = null
	for node in main._nodes:
		if node.kind == "herb" and not node.depleted():
			herb = node
			break
	check("grasses node exists", herb != null)
	if herb != null:
		var ground: Vector3 = main._terrain.ground_position(0.0, 6.0, 0.2)
		main._player.global_position = ground
		herb.global_position = main._terrain.ground_position(0.0, 4.6, 0.0)
		for rival in main._rivals:
			rival.global_position = Vector3(-40, 2, -40)
		for creature in main._creatures:
			creature.global_position = Vector3(40, 2, -40)
		main._farm_cooldown = 0.0
		main._player_attacker._wait = 0.0
		# Arcs host under current_scene (main), scan deep.
		var arcs_before := 0
		var stack: Array = [root]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			if n.get_script() != null and str(
					n.get_script().resource_path).ends_with("melee_arc.gd"):
				arcs_before += 1
			for c in n.get_children(): stack.append(c)
		main._auto_farm()
		await process_frame
		var arcs: Array = []
		stack = [root]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			if n.get_script() != null and str(
					n.get_script().resource_path).ends_with("melee_arc.gd"):
				arcs.append(n)
			for c in n.get_children(): stack.append(c)
		check("swing indicator arc on grasses",
			arcs.size() > arcs_before, arcs.size())
		if not arcs.is_empty():
			# Nearest arc is this swing; older arcs from
			# rival swings may still be fading elsewhere.
			var nearest: Node3D = arcs[0]
			for arc in arcs:
				if arc.global_position.distance_to(
						herb.global_position) < nearest.global_position.distance_to(herb.global_position):
					nearest = arc
			check("indicator visible at grasses height",
				nearest.visible and absf(nearest.global_position.y
					- herb.global_position.y) < 2.0,
				[nearest.global_position, herb.global_position])
		var anim: Node = main._body_anim(main._player)
		check("arm swing playing on farm interval",
			anim != null and float(anim.get("_attack")) < 1.0
			and is_equal_approx(float(anim.get("_attack_time")), 0.35),
			anim.get("_attack_time") if anim else "no anim")
		# Arm actually moves through the swing.
		var rig: Node = anim.get("rig") if anim else null
		var arm_r: Node3D = rig.find_child("ArmR", true, false) if rig else null # creator rig: joints under Rig child
		if arm_r != null:
			anim.pose(0.0, 0.0, str(anim.get("_style")), 0.15,
				false, false)
			var early := arm_r.rotation.x
			anim.pose(0.0, 0.0, str(anim.get("_style")), 0.65,
				false, false)
			check("arm angle travels through swing",
				absf(arm_r.rotation.x - early) > 0.2,
				[early, arm_r.rotation.x])
		else:
			check("arm angle travels through swing", false, "no ArmR")
	# Hyperion icons: dash previous skill medallion (Micheal
	# prefers it), jump spin cone, attack chakram donut.
	var tc: Control = load("res://game/touch_controls.gd").new()
	tc.skill_class = "starfall"
	tc.dash_class_unlocked = true
	tc.jump_class_unlocked = true
	check("hyperion dash previous medallion icon",
		tc.icon_for("dash").resource_path.ends_with("skill_starfall.png"),
		tc.icon_for("dash").resource_path)
	check("hyperion jump spin icon",
		tc.icon_for("jump").resource_path.ends_with("jump_starfall.png"),
		tc.icon_for("jump").resource_path)
	check("hyperion attack chakram donut icon",
		tc.icon_for("attack").resource_path.ends_with("chakram.png"),
		tc.icon_for("attack").resource_path)
	check("hyperion dash jump attack all distinct",
		tc.icon_for("dash") != tc.icon_for("jump")
		and tc.icon_for("attack") != tc.icon_for("dash")
		and tc.icon_for("attack") != tc.icon_for("jump"))
	for path in ["res://assets/icons/skill_starfall.png",
			"res://assets/icons/jump_starfall.png",
			"res://assets/icons/chakram.png"]:
		var img := Image.load_from_file(path)
		check("icon 512 transparent corner " + path.get_file(),
			img != null and img.get_size() == Vector2i(512, 512)
			and img.get_pixel(0, 0).a == 0.0)
	tc.free()
	print("EDGE SMOKE SWING ", _pass, " PASS ", _fail, " FAIL")
	quit(1 if _fail > 0 else 0)

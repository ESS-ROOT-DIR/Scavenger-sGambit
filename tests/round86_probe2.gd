extends SceneTree
## Round eighty-six probe 2: forced end-of-Act1
## states carried through transition into Act 2.
func lilith(main: Node) -> Node:
	for r in main._rivals:
		if r.class_id == "phantom":
			return r
	return null

func run_case(main: Node, case_name: String) -> void:
	main._meta.difficulty = 2
	main.run_seed = 4242
	main._reset_run(false)
	main._transition_stage = -1
	main.build_act(0)
	main._started = true
	main._panel.visible = false
	main._panel_id = ""
	main._revealed = false
	main._reveal_act()
	paused = false
	var r := lilith(main)
	r.set_meta("level", 5)
	main._apply_rival_mobility(r, "phantom", 5)
	main._player_health.max_health = 100000.0
	main._player_health.health = 100000.0
	for f in 120:
		await physics_frame
	match case_name:
		"climbing":
			r.climbing = true
			r._normal = Vector3(0, 0, 1)
			r.move_input = Vector2(0, -1)
		"climbing_down":
			r.climbing = true
			r._normal = Vector3(0, 0, 1)
			r.move_input = Vector2(0, 1)
		"climbing_side":
			r.climbing = true
			r._normal = Vector3(0, 0, 1)
			r.move_input = Vector2(1, 0)
		"crouching":
			r.set_crouch(true)
		"dashing":
			r.dash(Vector3(1, 0, 0))
		"stealthed":
			main._set_rival_stealth(r, true)
		"dead":
			r.health_node.health = 0.0
			main._on_rival_died(r)
		"stunned":
			r.set_meta("stun_left", 3.0)
			r.brain.enabled = false
		"mantle":
			r._mantle = 0.35
			r._normal = Vector3(0, 0, 1)
		"regrab":
			r._regrab = 2.0
		"roof":
			if not main._structure_anchors.is_empty():
				var a: Vector2 = main._structure_anchors[0]
				r.global_position = Vector3(a.x,
					main._terrain.height_at(a.x, a.y) + 6.0,
					a.y)
		"inside_structure":
			if not main._structure_anchors.is_empty():
				var a2: Vector2 = main._structure_anchors[0]
				r.global_position = main._terrain.ground_position(
					a2.x, a2.y, 0.1)
	print("CASE ", case_name, " pre climb=", r.climbing,
		" crouch=", r.crouching, " dash=", r.dashing,
		" stealth=", r.get_meta("stealthed", false),
		" alive=", r.alive, " pos=", r.global_position)
	main._begin_act_transition(1)
	var waited := 0
	while not main._revealed and waited < 1800:
		await physics_frame
		waited += 1
	r = lilith(main)
	var max_pen := -9.0
	var pen_f := 0
	var stuck_s := 0
	var dist := 0.0
	var last: Vector3 = r.global_position
	var climb_f := 0
	var crouch_f := 0
	var brain_off_f := 0
	for f in 900:
		await physics_frame
		var pen: float = main._terrain.height_at(
			r.global_position.x, r.global_position.z) \
			- r.global_position.y
		max_pen = maxf(max_pen, pen)
		if pen > 0.3: pen_f += 1
		if r.climbing: climb_f += 1
		if r.crouching: crouch_f += 1
		if not r.brain.enabled: brain_off_f += 1
		if f % 60 == 59:
			var d := Vector2(r.global_position.x - last.x,
				r.global_position.z - last.z).length()
			dist += d
			if d < 0.2 and r.alive: stuck_s += 1
			last = r.global_position
	print("CASE ", case_name, " act2 max_pen=%.2f" % max_pen,
		" pen_f=", pen_f, " stuck_s=", stuck_s,
		" dist=%.1f" % dist, " climb_f=", climb_f,
		" crouch_f=", crouch_f,
		" brain_off_f=", brain_off_f,
		" end pos=", r.global_position,
		" climb=", r.climbing, " crouch=", r.crouching,
		" brain=", r.brain.enabled, " alive=", r.alive,
		" visible=", r.visible)

func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	for c in ["climbing", "climbing_down", "climbing_side",
			"crouching", "dashing", "stealthed", "dead",
			"stunned", "mantle", "regrab", "roof",
			"inside_structure"]:
		await run_case(main, c)
	quit(0)

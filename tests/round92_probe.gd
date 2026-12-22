extends SceneTree
## Round ninety-two probe: standing straight, no
## kiting, jump backwards. Print camera yaw,
## facing yaw, visual front, eye offset, jump
## velocity and displacement for standing variants.
func _eyes(player: Node3D) -> Array:
	var out: Array = []
	var stack: Array = [player]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if str(n.name) in ["EyeWhite", "Nose"]:
			out.append([str(n.name),
				(n as Node3D).global_position
				- player.global_position])
		stack.append_array(n.get_children())
	return out

func _run() -> void:
	await process_frame
	root.size = Vector2i(1600, 900)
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
	for i in 10:
		await physics_frame
	main._level = 1
	var p: Node3D = main._player
	for label in ["standing_no_stick",
			"standing_stick_forward",
			"standing_cam_swung"]:
		p.velocity = Vector3.ZERO
		p.jump_arc_active = false
		p.leap_active = false
		main._cam_yaw = 0.7
		p.facing_yaw = 0.7
		main._touch.stick = Vector2.ZERO
		if label == "standing_stick_forward":
			main._touch.stick = Vector2(0, -1)
		if label == "standing_cam_swung":
			main._cam_yaw = 0.7 + PI
		for i in 30:
			main._process(1.0 / 60.0)
			await physics_frame
		var start: Vector3 = p.global_position
		var visual: Node3D = p.get_node_or_null("Visual")
		if visual == null:
			for c in p.get_children():
				if c is Node3D and c.get_child_count() > 0:
					visual = c
		print(label, " cam_yaw=", main._cam_yaw,
			" facing_yaw=", p.facing_yaw,
			" facing=", p.facing,
			" move_input=", p.move_input,
			" eyes=", _eyes(p))
		main._on_jump()
		print(label, " jump_velocity=", p._jump_velocity,
			" vel=", p.velocity)
		for i in 45:
			main._process(1.0 / 60.0)
			await physics_frame
		print(label, " displacement=",
			p.global_position - start)
	main._touch.stick = Vector2.ZERO
	quit(0)

func _init() -> void:
	_run()

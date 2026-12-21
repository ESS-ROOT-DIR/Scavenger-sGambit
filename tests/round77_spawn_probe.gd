extends SceneTree
## Round seventy-seven probe: rival spawn drop heights.
## godot --headless --fixed-fps 60 -s tests/round77_spawn_probe.gd

func _report(main: Node, tag: String) -> void:
	for i in main._rivals.size():
		var r: Node3D = main._rivals[i]
		var ground: float = main._terrain.height_at(
			r.global_position.x, r.global_position.z)
		print(tag, " rival", i, " ", r.rival_name,
			" dy=%.2f" % (r.global_position.y - ground),
			" settling=", r.get_meta("respawn_settling", false),
			" brain=", r.brain.enabled if r.brain else "none",
			" floor=", r.is_on_floor(),
			" vel=%.2f" % r.velocity.length(),
			" bystander=", r.get_meta("arena_bystander", false))

func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.drafted_relics = []
	main._meta.kept_relic = {}
	main._meta.class_relics = {}
	main._meta.difficulty = 3
	main._reset_run(false)
	main._transition_stage = -1
	main._transition_left = 0.0
	for act_i in 5:
		main.build_act(act_i)
		main._started = true
		main._panel.visible = false
		main._panel_id = ""
		_report(main, "act%d built" % act_i)
		main._revealed = false
		main._reveal_act()
		_report(main, "act%d revealed" % act_i)
		paused = false
		for f in 180:
			await physics_frame
		_report(main, "act%d +3s" % act_i)
		# Death respawn path on rival 0.
		var r: Node3D = main._rivals[0]
		var at: Vector2 = main._spawns[1]
		r.respawn(main._terrain.ground_position(at.x, at.y, 0.1))
		_report(main, "act%d respawn" % act_i)
		for f in 180:
			await physics_frame
		_report(main, "act%d respawn+3s" % act_i)
	quit(0)

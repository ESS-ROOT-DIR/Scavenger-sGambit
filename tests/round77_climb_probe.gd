extends SceneTree
## Round seventy-seven probe: Vex/Nyx vs structures.
## godot --headless --fixed-fps 60 -s tests/round77_climb_probe.gd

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
	main.build_act(2)
	main._started = true
	main._panel.visible = false
	main._panel_id = ""
	main._revealed = false
	main._reveal_act()
	paused = false
	for f in 120:
		await physics_frame
	print("anchors=", main._structure_anchors)
	print("structures=", main._structures)
	for idx in [2, 6]:
		var r: Node3D = main._rivals[idx]
		print(r.rival_name, " arch=", main._rival_archetype(idx),
			" can_climb=", r.abilities.can_climb,
			" climb_speed=", r.feel.climb_speed,
			" level=", r.get_meta("level", -1),
			" pos=", r.global_position)
	# Park Vex and Nyx outside each structure, brain on,
	# watch 8s: climbing state, height, displacement.
	for a in main._structure_anchors.size():
		var anchor: Vector2 = main._structure_anchors[a]
		for idx in [2, 6]:
			var r: Node3D = main._rivals[idx]
			var out := anchor.normalized()
			var at := anchor + out * 7.0
			r.global_position = main._terrain.ground_position(
				at.x, at.y, 0.2)
			r.velocity = Vector3.ZERO
			r.brain.enabled = true
			var start := r.global_position
			var climb_frames := 0
			var max_dy := 0.0
			for f in 480:
				await physics_frame
				if r.climbing:
					climb_frames += 1
				var dy: float = r.global_position.y \
					- main._terrain.height_at(
						r.global_position.x, r.global_position.z)
				max_dy = maxf(max_dy, dy)
			print("anchor", a, " ", r.rival_name,
				" climb_frames=", climb_frames,
				" max_dy=%.2f" % max_dy,
				" moved=%.2f" % start.distance_to(r.global_position),
				" end=", r.global_position,
				" climbing=", r.climbing,
				" floor=", r.is_on_floor(),
				" vel=%.2f" % r.velocity.length())
	quit(0)

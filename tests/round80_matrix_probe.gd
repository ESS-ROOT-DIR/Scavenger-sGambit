extends SceneTree
## Round eighty matrix probe: every rival archetype,
## Acts 1-4, Nightmare roster, level 5 kits live.
## Tracks vy flips, air frames, penetration, stuck
## seconds, distance. Run by hand.
func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	for act in [0, 1, 2, 3]:
		main._meta.difficulty = 3
		main.run_seed = 4242
		main._reset_run(false)
		main._transition_stage = -1
		main.build_act(act)
		main._started = true
		main._panel.visible = false
		main._panel_id = ""
		main._revealed = false
		main._reveal_act()
		paused = false
		for r in main._rivals:
			r.set_meta("level", 5)
			main._apply_rival_mobility(r, r.class_id, 5)
		var stats := {}
		for r in main._rivals:
			stats[r.name] = {"arch": r.class_id, "flips": 0,
				"prev_vy": 0.0, "air": 0, "climb": 0,
				"max_pen": -9.0, "stuck": 0,
				"last": r.global_position, "dist": 0.0,
				"inside": 0}
		for f in 900:
			await physics_frame
			for r in main._rivals:
				if not is_instance_valid(r):
					continue
				var s: Dictionary = stats[r.name]
				var vy: float = r.velocity.y
				if signf(vy) != signf(s.prev_vy) \
						and absf(vy) > 0.5 \
						and absf(s.prev_vy) > 0.5:
					s.flips += 1
				s.prev_vy = vy
				if not r.is_on_floor():
					s.air += 1
				if r.climbing:
					s.climb += 1
				var pen: float = main._terrain.height_at(
					r.global_position.x,
					r.global_position.z) - r.global_position.y
				s.max_pen = maxf(s.max_pen, pen)
				for a in main._structure_anchors:
					if Vector2(r.global_position.x,
							r.global_position.z).distance_to(a) < 3.5:
						s.inside += 1
						break
				s.dist += Vector2(
					r.global_position.x - s.last.x,
					r.global_position.z - s.last.z).length() \
					if f % 60 != 59 else 0.0
				if f % 60 == 59:
					if Vector2(r.global_position.x - s.last.x,
							r.global_position.z
							- s.last.z).length() < 0.2 \
							and r.alive:
						s.stuck += 1
					s.last = r.global_position
		print("ACT ", act + 1, " rivals ", main._rivals.size())
		for k in stats:
			var s: Dictionary = stats[k]
			print("  ", k, " ", s.arch, " flips ", s.flips,
				" air ", s.air, " climb ", s.climb,
				" max_pen %.2f" % s.max_pen,
				" stuck_s ", s.stuck, " inside_fp ", s.inside)
	quit(0)

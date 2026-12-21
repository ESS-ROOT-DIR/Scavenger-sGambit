extends SceneTree
## Round eighty-six probe: Act 2 Lilith stuck in
## ground. Real Act1 -> transition -> Act2, Hell,
## several seeds, Lilith level 5 in Act 1 so climb,
## veil, shadow step are live before the port.
## Tracks penetration, stuck seconds, state carry.
func lilith(main: Node) -> Node:
	for r in main._rivals:
		if r.class_id == "phantom":
			return r
	return null

func snap(tag: String, main: Node, r: Node) -> void:
	if r == null:
		print(tag, " NO LILITH rivals=", main._rivals.size())
		return
	var pen: float = main._terrain.height_at(
		r.global_position.x, r.global_position.z) \
		- r.global_position.y
	print(tag, " pos=", r.global_position,
		" pen=%.2f" % pen, " vel=", r.velocity,
		" floor=", r.is_on_floor(),
		" climb=", r.climbing, " crouch=", r.crouching,
		" dash=", r.dashing,
		" brain=", r.brain.enabled,
		" settling=", r.get_meta("respawn_settling", false),
		" stealthed=", r.get_meta("stealthed", false),
		" move_in=", r.move_input,
		" level=", r.get_meta("level", -1),
		" alive=", r.alive)

func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	for seed_v in [4242, 777, 12345, 99991, 31337]:
		main._meta.difficulty = 2
		main.run_seed = seed_v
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
		if r == null:
			print("seed ", seed_v, " no phantom roster=",
				main._rivals.size())
			continue
		r.set_meta("level", 5)
		main._apply_rival_mobility(r, "phantom", 5)
		main._player_health.max_health = 100000.0
		main._player_health.health = 100000.0
		for f in 600:
			await physics_frame
		snap("seed %d act1-end" % seed_v, main, r)
		main._begin_act_transition(1)
		var waited := 0
		while not main._revealed and waited < 1800:
			await physics_frame
			waited += 1
		print("seed ", seed_v, " transition waited ",
			waited, " revealed=", main._revealed,
			" act=", main.act)
		r = lilith(main)
		snap("seed %d act2-reveal" % seed_v, main, r)
		var max_pen := -9.0
		var stuck_s := 0
		var climb_f := 0
		var settle_f := 0
		var brain_off_f := 0
		var crouch_f := 0
		var stealth_f := 0
		var dist := 0.0
		var last: Vector3 = r.global_position
		var pen_frames := 0
		for f in 1200:
			await physics_frame
			if not is_instance_valid(r):
				break
			var pen: float = main._terrain.height_at(
				r.global_position.x,
				r.global_position.z) - r.global_position.y
			max_pen = maxf(max_pen, pen)
			if pen > 0.3:
				pen_frames += 1
				if pen_frames % 60 == 1:
					snap("seed %d act2 f%d PEN" % [seed_v, f],
						main, r)
			if r.climbing: climb_f += 1
			if bool(r.get_meta("respawn_settling", false)):
				settle_f += 1
			if not r.brain.enabled: brain_off_f += 1
			if r.crouching: crouch_f += 1
			if bool(r.get_meta("stealthed", false)):
				stealth_f += 1
			if f % 60 == 59:
				var d := Vector2(
					r.global_position.x - last.x,
					r.global_position.z - last.z).length()
				dist += d
				if d < 0.2 and r.alive:
					stuck_s += 1
					snap("seed %d act2 f%d STUCK" % [seed_v, f],
						main, r)
				last = r.global_position
		print("seed ", seed_v, " act2 max_pen=%.2f" % max_pen,
			" pen_frames=", pen_frames,
			" stuck_s=", stuck_s, " dist=%.1f" % dist,
			" climb_f=", climb_f, " settle_f=", settle_f,
			" brain_off_f=", brain_off_f,
			" crouch_f=", crouch_f,
			" stealth_f=", stealth_f)
		snap("seed %d act2-end" % seed_v, main, r)
	quit(0)

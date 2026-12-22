extends SceneTree
## Round ninety-five (Micheal 2026-12-22 06:22 EST):
## "not ONLY straight up on a jump... I can't move
## while jumping now. It's just not supposed to make
## me auto jump backwards. I need to control where
## jump goes, still. That's on Vulcan, hope rest
## are ok as well."
##
## Round ninety-two overcorrected: it killed all
## horizontal jump travel. Law now: the stick
## steers the arc, camera-relative, live mid-arc.
## No stick, no horizontal travel, so nothing auto
## jumps backwards. Stick back travels back only
## because he asked. Facing never buys jump travel.
## One player body serves all nine classes, so the
## arc law is the same for every class; class jump
## abilities (leap, rocket boost, disengage) keep
## their own travel.

var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func _floor() -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(240, 1, 240)
	shape.shape = box
	shape.position.y = -0.5
	body.add_child(shape)
	return body

func _body(at: Vector3, facing_yaw: float,
		move_yaw: float, input: Vector2) -> Node3D:
	var p: Node3D = load(
		"res://game/player.gd").new()
	root.add_child(p)
	p.global_position = at
	p.facing_yaw = facing_yaw
	p.move_yaw = move_yaw
	p.move_input = input
	return p

## Airborne drift only: after landing the wish
## legitimately runs the body again.
func _jump_travel(p: Node3D) -> Vector3:
	for i in 10:
		await physics_frame
	var start: Vector3 = p.global_position
	p.press_jump()
	var peak := 0.0
	var drift := Vector3.ZERO
	for i in 40:
		await physics_frame
		peak = maxf(peak,
			p.global_position.y - start.y)
		if p.global_position.y > start.y + 0.05:
			var flat: Vector3 = p.global_position \
				- start
			if Vector2(flat.x, flat.z).length() \
					> Vector2(drift.x,
						drift.z).length():
				drift = flat
	drift.y = peak
	return drift

func _run() -> void:
	await process_frame
	root.add_child(_floor())

	# No stick standing straight: up and fall in
	# place. Nothing auto jumps backwards.
	var a := _body(Vector3(0, 0.1, 0), 0.7, 0.7,
		Vector2.ZERO)
	var ta := await _jump_travel(a)
	check("no stick jump rises", ta.y > 0.5, ta)
	check("no stick jump no auto travel",
		Vector2(ta.x, ta.z).length() < 0.05, ta)
	a.queue_free()
	await process_frame

	# Stick forward travels camera-forward even
	# with the body facing dead opposite: the
	# stick owns the arc, facing buys nothing.
	var b := _body(Vector3(10, 0.1, 0), PI, 0.0,
		Vector2(0, 1))
	var tb := await _jump_travel(b)
	check("forward stick jump travels forward",
		tb.z < -1.5 and absf(tb.x) < 0.4, tb)
	b.queue_free()
	await process_frame

	# Mid-arc steering: forward off the ground,
	# stick right halfway up, arc bends right.
	var c := _body(Vector3(20, 0.1, 0), 0.0, 0.0,
		Vector2.ZERO)
	for i in 10:
		await physics_frame
	var cstart: Vector3 = c.global_position
	c.move_input = Vector2(0, 1)
	c.press_jump()
	var cdrift := Vector3.ZERO
	for i in 40:
		await physics_frame
		if i == 10:
			c.move_input = Vector2(1, 0)
		if c.global_position.y > cstart.y + 0.05:
			cdrift = c.global_position - cstart
	check("mid-arc stick steers jump",
		cdrift.x > 0.7 and cdrift.z < -0.4, cdrift)
	c.queue_free()
	await process_frame

	# Stick back travels back because he asked,
	# never on its own.
	var d := _body(Vector3(30, 0.1, 0), 0.0, 0.0,
		Vector2(0, -1))
	var td := await _jump_travel(d)
	check("back stick jump travels back on ask",
		td.z > 1.5 and absf(td.x) < 0.4, td)
	d.queue_free()
	await process_frame

	# All nine classes share the one body and the
	# one arc law: forward stick, forward travel.
	var ids := ["shield", "archer", "climber",
		"bomber", "mage", "healer", "phantom",
		"monk", "starfall"]
	var bad: Array = []
	for i in ids.size():
		var p := _body(Vector3(40 + i * 10, 0.1, 0),
			0.0, 0.0, Vector2(0, 1))
		p.set_class(ids[i])
		for j in 10:
			await physics_frame
		p.press_jump()
		for j in 6:
			await physics_frame
		if p.velocity.z > -3.0:
			bad.append([ids[i], p.velocity])
		p.queue_free()
		await process_frame
	check("all classes jump steers forward",
		bad.is_empty(), bad)

	# Air jump steers too: second press mid-arc
	# with stick right bends the arc right.
	var e := _body(Vector3(-20, 0.1, 0), 0.0, 0.0,
		Vector2.ZERO)
	for i in 10:
		await physics_frame
	e.press_jump()
	for i in 8:
		await physics_frame
	e.move_input = Vector2(1, 0)
	e.press_jump()
	for i in 4:
		await physics_frame
	check("air jump steers with stick",
		e.velocity.x > 3.0, e.velocity)
	e.queue_free()
	await process_frame

	# Controls: Artemis disengage is still the one
	# intentional backward dash, Vulcan rocket
	# boost still travels facing.
	var f := _body(Vector3(-30, 0.1, 0), 0.0, 0.0,
		Vector2.ZERO)
	f.dash_reverse = true
	for i in 10:
		await physics_frame
	f.press_dash()
	check("artemis disengage still backward",
		f._dash_dir.z > 0.9, f._dash_dir)
	f.queue_free()
	await process_frame

	var g := _body(Vector3(-40, 0.1, 0), 0.0, 0.0,
		Vector2(0, -1))
	for i in 10:
		await physics_frame
	g.press_dash()
	g.press_heroic_leap()
	check("rocket boost still travels facing",
		g._dash_dir.z < -0.9
		and g._leap_velocity.z < -1.0,
		[g._dash_dir, g._leap_velocity])
	g.queue_free()
	await process_frame

	# Sign chain end to end, real phone input:
	# Vulcan walking forward, stick pushed
	# up-screen through main._process, then jump.
	# Walking forward must jump forward, never
	# backwards. Camera yaw 0 looks down -z, so
	# forward travel is negative z.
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
	main._level = 1
	main._cam_yaw = 0.0
	main._player.facing_yaw = 0.0
	main._player.velocity = Vector3.ZERO
	main._touch.stick = Vector2(0, -1)
	for i in 30:
		main._process(1.0 / 60.0)
		await physics_frame
	var walk_start: Vector3 = \
		main._player.global_position
	main._on_jump()
	var jump_drift := Vector3.ZERO
	for i in 40:
		main._process(1.0 / 60.0)
		await physics_frame
		if main._player.global_position.y \
				> walk_start.y + 0.05:
			jump_drift = main._player.global_position \
				- walk_start
	main._touch.stick = Vector2.ZERO
	check("walking forward jump travels forward",
		jump_drift.z < -0.5, jump_drift)
	main.queue_free()

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

func _init() -> void:
	_run()

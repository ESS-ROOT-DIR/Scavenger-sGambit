extends SceneTree
## Round ninety-two (Micheal 2026-12-21 21:17 EST):
## "I wasn't even kiting dude. I was just standing
## straight it's just jumping backwards."
##
## Rounds seventy-five, eighty-nine, and ninety-one
## each added horizontal logic to the regular jump
## (facing capture, stick magnitude, kiting facing
## law) and he still saw backward travel standing
## straight, so this round killed all horizontal
## travel. Round ninety-five superseded that
## overcorrection (2026-12-22 06:22 EST): the
## stick steers the arc camera-relative, no stick
## means no travel, back stick travels back only
## on ask. Checks below read current law, same
## count. Artemis disengage dash and Vulcan
## rocket boost controls unchanged.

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
	box.size = Vector3(120, 1, 120)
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
		# Airborne drift only: after landing the
		# wish legitimately runs the body again.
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

	# Standing straight: camera and body aligned,
	# stick full forward. Travels the wish.
	var a := _body(Vector3(0, 0.1, 0), 0.7, 0.7,
		Vector2(0, 1))
	var ta := await _jump_travel(a)
	check("standing forward jump rises",
		ta.y > 0.5, ta)
	check("standing forward jump travels wish",
		Vector2(ta.x, ta.z).dot(Vector2(
			-sin(0.7), -cos(0.7))) > 1.5, ta)
	a.queue_free()
	await process_frame

	# Standing straight, stick full back: travels
	# back because he asked, never on its own.
	var b := _body(Vector3(10, 0.1, 0), 0.7, 0.7,
		Vector2(0, -1))
	var tb := await _jump_travel(b)
	check("standing back jump travels back on ask",
		Vector2(tb.x, tb.z).dot(Vector2(
			-sin(0.7), -cos(0.7))) < -1.5, tb)
	b.queue_free()
	await process_frame

	# Camera swung opposite the body, stick strafe:
	# travel follows the camera-relative wish,
	# never facing.
	var c := _body(Vector3(20, 0.1, 0), 0.7,
		0.7 + PI, Vector2(1, 0))
	var tc := await _jump_travel(c)
	check("camera opposite jump travels wish",
		Vector2(tc.x, tc.z).dot(Vector2(
			cos(0.7 + PI), -sin(0.7 + PI))) > 1.5, tc)
	c.queue_free()
	await process_frame

	# Running jump: stick held forward keeps
	# travelling forward through the arc.
	var d := _body(Vector3(30, 0.1, 0), 0.0, 0.0,
		Vector2(0, 1))
	for i in 10:
		await physics_frame
	d.velocity = Vector3(0, 0, -6)
	var dstart: Vector3 = d.global_position
	d.press_jump()
	var td := Vector3.ZERO
	for i in 40:
		await physics_frame
		if d.global_position.y > dstart.y + 0.05:
			var flat: Vector3 = d.global_position \
				- dstart
			if Vector2(flat.x, flat.z).length() \
					> Vector2(td.x, td.z).length():
				td = flat
	check("running jump travels forward",
		td.z < -1.5, td)
	d.queue_free()
	await process_frame

	# Control: Artemis disengage is the one
	# intentional backward travel, dash only.
	var e := _body(Vector3(40, 0.1, 0), 0.0, 0.0,
		Vector2.ZERO)
	e.dash_reverse = true
	for i in 10:
		await physics_frame
	e.press_dash()
	check("artemis disengage still backward",
		e._dash_dir.z > 0.9, e._dash_dir)
	e.queue_free()
	await process_frame

	# Control: Vulcan rocket boost dash still
	# travels character facing, never backward.
	var f := _body(Vector3(50, 0.1, 0), 0.0, 0.0,
		Vector2(0, -1))
	for i in 10:
		await physics_frame
	f.press_dash()
	f.press_heroic_leap()
	check("rocket boost still travels facing",
		f._dash_dir.z < -0.9
		and f._leap_velocity.z < -1.0,
		[f._dash_dir, f._leap_velocity])
	f.queue_free()

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

func _init() -> void:
	_run()

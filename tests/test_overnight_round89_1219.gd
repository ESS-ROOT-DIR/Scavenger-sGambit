extends SceneTree
## Round eighty-nine (Micheal 2026-12-21 20:48 EST):
## Vulcan still jumping backwards with regular jump,
## and his dash icon changed to a bomb.
##
## Regular jump was the one jump round seventy-five
## missed: press_jump set only vy, so the arc's
## horizontal travel read the backpedal stick and a
## kiting Vulcan hopped backward from his facing.
## Dash icon read skill_bomber, a bomb, while the
## jump icon is already the big bomb: two bombs.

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
	box.size = Vector3(80, 1, 80)
	shape.shape = box
	shape.position.y = -0.5
	body.add_child(shape)
	return body

func _run() -> void:
	await process_frame
	root.add_child(_floor())
	var Player := load("res://game/player.gd")

	# Backpedal regular jump: character faces -x,
	# camera yaw 0, stick pulled straight back.
	# Round ninety-five law supersedes the facing
	# arc and the vertical-only arc: the stick
	# steers the jump camera-relative, so back
	# stick travels back on ask, never sideways
	# along facing.
	var p: Node3D = Player.new()
	root.add_child(p)
	p.global_position = Vector3(0, 0.1, 0)
	p.facing_yaw = PI / 2.0
	p.move_yaw = 0.0
	p.move_input = Vector2(0, -1)
	for i in 10:
		await physics_frame
	check("player grounded before jump", p.is_on_floor())
	var start: Vector3 = p.global_position
	p.press_jump()
	for i in 20:
		await physics_frame
	var travelled: Vector3 = p.global_position - start
	check("regular jump no sideways travel",
		absf(travelled.x) < 0.05, travelled)
	check("back stick jump travels back on ask",
		travelled.z > 1.0, travelled)
	p.queue_free()
	await process_frame

	# Standing jump stays standing: no stick, no
	# lurch along facing.
	var q: Node3D = Player.new()
	root.add_child(q)
	q.global_position = Vector3(10, 0.1, 10)
	q.facing_yaw = PI / 2.0
	q.move_yaw = 0.0
	q.move_input = Vector2.ZERO
	for i in 10:
		await physics_frame
	var qstart: Vector3 = q.global_position
	q.press_jump()
	for i in 20:
		await physics_frame
	var qtravel: Vector3 = q.global_position - qstart
	check("standing jump has no horizontal lurch",
		Vector2(qtravel.x, qtravel.z).length() < 0.05,
		qtravel)
	q.queue_free()
	await process_frame

	# Dash icon: Vulcan dash is the rocket boost,
	# jump is the big bomb. Distinct art, dash
	# never a bomb again.
	var Touch := load("res://game/touch_controls.gd")
	var touch: Control = Touch.new()
	root.add_child(touch)
	touch.skill_class = "bomber"
	touch.dash_class_unlocked = true
	touch.jump_class_unlocked = true
	var dash_icon: Texture2D = touch.icon_for("dash")
	var jump_icon: Texture2D = touch.icon_for("jump")
	# Round ninety-one moved this to rocket boost
	# art: "was a rocket boost, not boots".
	check("vulcan dash icon is rocket art",
		dash_icon.resource_path.ends_with(
			"dash_rocket_boost.png"),
		dash_icon.resource_path)
	check("vulcan jump icon stays big bomb",
		jump_icon.resource_path.ends_with(
			"big_bomb.png"),
		jump_icon.resource_path)
	check("vulcan dash and jump icons distinct",
		dash_icon.resource_path
			!= jump_icon.resource_path)
	touch.queue_free()

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

func _init() -> void:
	_run()

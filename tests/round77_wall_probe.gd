extends SceneTree
## Round seventy-seven probe: climbers vs half building.
## godot --headless --fixed-fps 60 -s tests/round77_wall_probe.gd
const Rival := preload("res://game/rival.gd")

func _box(at: Vector3, size: Vector3, climbable: bool) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	if climbable:
		body.add_to_group("climbable")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	root.add_child(body)
	return body

func _run(arch: String, wall_h: float, lip: bool) -> void:
	var r: Node3D = Rival.new()
	r.setup(arch, Color.WHITE, arch, 0)
	root.add_child(r)
	r.global_position = Vector3(0, 0.2, 2.0)
	r.abilities.can_climb = true
	r.brain.enabled = false
	r.brain.set_physics_process(false)
	r.brain.set_process(false)
	r.move_input = Vector2(0, -1)
	r.view_yaw = 0.0
	r.facing = Vector3(0, 0, -1)
	var max_y := 0.0
	var climb_frames := 0
	for f in 600:
		await physics_frame
		max_y = maxf(max_y, r.global_position.y)
		if r.climbing:
			climb_frames += 1
	print(arch, " wall_h=", wall_h, " lip=", lip,
		" max_y=%.2f" % max_y,
		" end=", r.global_position,
		" climbing=", r.climbing,
		" climb_frames=", climb_frames,
		" floor=", r.is_on_floor())
	r.free()
	await physics_frame

func _init() -> void:
	_box(Vector3(0, -0.5, 0), Vector3(40, 1, 40), false)
	for wall_h in [3.0, 6.0]:
		for lip in [false, true]:
			# Wall face at z=0, body extends z<0.
			var wall := StaticBody3D.new()
			wall.collision_layer = 1
			wall.collision_mask = 0
			wall.add_to_group("climbable")
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(6, wall_h, 2)
			shape.shape = box
			wall.add_child(shape)
			wall.position = Vector3(0, wall_h * 0.5, -1)
			root.add_child(wall)
			var lip_body: StaticBody3D = null
			if lip:
				lip_body = _box(Vector3(0, wall_h + 0.15, -0.6),
					Vector3(6, 0.3, 2.8), true)
			await _run("climber", wall_h, lip)
			await _run("phantom", wall_h, lip)
			wall.free()
			if lip_body != null:
				lip_body.free()
			await physics_frame
	quit(0)

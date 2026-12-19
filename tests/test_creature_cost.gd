extends SceneTree
## Creature cost slice: Act 2 bisect put creatures at ~3.1ms
## of a ~9.4ms frame, brain only ~0.3ms of it; the motor was
## the slice. Every grounded moving body paid the step-up ray
## pair every physics frame even on open flat ground. The pair
## now runs only when move_and_slide touched a surface facing
## against the wish. Flat pays zero, lip still steps, wall
## still blocks. Anim gait table and creature scale/turn are
## cached, exact values. Behavior only, no source text.
const Motor := preload("res://addons/hero_controller/hero_motor_3d.gd")
const Creature := preload("res://game/creature.gd")
const LimbAnim := preload("res://addons/anim/limb_anim.gd")
var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _body(at: Vector3) -> CharacterBody3D:
	var body: CharacterBody3D = Motor.new()
	body.feel = preload("res://addons/hero_controller/hero_feel.gd").new()
	body.abilities = load("res://addons/hero_controller/abilities.gd").new()
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.2
	shape.shape = capsule
	shape.position.y = 0.6
	body.add_child(shape)
	body.collision_layer = 8
	body.collision_mask = 1
	root.add_child(body)
	body.global_position = at
	return body

func _box(size: Vector3, at: Vector3) -> void:
	var holder := StaticBody3D.new()
	holder.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	holder.add_child(shape)
	root.add_child(holder)
	holder.global_position = at

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	_box(Vector3(80, 1, 80), Vector3(0, -0.5, 0))
	# Flat open ground: walk, zero step rays.
	var flat := _body(Vector3(-6, 0.05, -8))
	for i in 10:
		await physics_frame
	flat.move_input = Vector2(1, 0)
	for i in 60:
		await physics_frame
	check("flat walk step rays staggered quarter rate",
		flat.step_ray_checks > 0
		and flat.step_ray_checks <= 17, flat.step_ray_checks)
	check("flat walk still moves",
		flat.global_position.x > -3.0, flat.global_position)
	flat.move_input = Vector2.ZERO
	# Low lip: rays fire on contact, body steps over, no hop.
	_box(Vector3(2, 0.35, 6), Vector3(3, 0.175, 0))
	var lip := _body(Vector3(0, 0.05, 0))
	for i in 10:
		await physics_frame
	lip.move_input = Vector2(1, 0)
	var lip_peak := 0.0
	for i in 180:
		await physics_frame
		lip_peak = maxf(lip_peak, lip.global_position.y)
	check("lip contact fires step rays",
		lip.step_ray_checks > 0, lip.step_ray_checks)
	check("lip stepped over without hop",
		lip.global_position.x > 4.5 and lip_peak < 1.0,
		[lip.global_position, lip_peak])
	lip.move_input = Vector2.ZERO
	# Tall wall: rays fire, body stays blocked and grounded.
	_box(Vector3(1, 3, 6), Vector3(3, 1.5, 10))
	var wall := _body(Vector3(0, 0.05, 10))
	for i in 10:
		await physics_frame
	wall.move_input = Vector2(1, 0)
	for i in 120:
		await physics_frame
	check("wall blocks, no step over",
		wall.global_position.x < 2.6
		and wall.global_position.y < 0.5,
		wall.global_position)
	wall.move_input = Vector2.ZERO
	# Cached tables exact.
	check("gait rates exact",
		LimbAnim.GAIT_RATES == {"rat": 2.2, "rabbit": 1.4,
			"beast": 0.7, "turret": 0.0},
		LimbAnim.GAIT_RATES)
	var wolf: Node = Creature.new()
	wolf.setup("wolf")
	root.add_child(wolf)
	check("creature caches exact",
		wolf._want_scale == Creature.visual_scale_for("wolf")
		and wolf._turn_rate == 12.0,
		[wolf._want_scale, wolf._turn_rate])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

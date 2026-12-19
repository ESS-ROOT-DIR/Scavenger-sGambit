extends SceneTree
## Act 2 lag, landmarks/seasonal era: motor physics gates.
## Every moving body paid a climb-wall ray per physics frame
## even when can_climb was false, and every grounded body paid
## a no-stack shape query though no shipped body disables
## stacking. Both gated exactly; bat hover ground ray cached
## 4 frames staggered. Behavior only, no source text.
const Motor := preload("res://addons/hero_controller/hero_motor_3d.gd")
const Creature := preload("res://game/creature.gd")
var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _body(can_stack: bool, can_climb: bool) -> CharacterBody3D:
	var body: CharacterBody3D = Motor.new()
	body.feel = preload("res://addons/hero_controller/hero_feel.gd").new()
	var abilities = load("res://addons/hero_controller/abilities.gd").new()
	abilities.can_stack = can_stack
	abilities.can_climb = can_climb
	body.abilities = abilities
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.2
	shape.shape = capsule
	shape.position.y = 0.6
	body.add_child(shape)
	return body

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	var base_count: int = Motor._no_stack_bodies
	var plain := _body(true, false)
	root.add_child(plain)
	check("stacking body does not arm the query gate",
		Motor._no_stack_bodies == base_count, Motor._no_stack_bodies)
	var no_stack := _body(false, false)
	root.add_child(no_stack)
	check("no-stack body arms the query gate",
		Motor._no_stack_bodies == base_count + 1, Motor._no_stack_bodies)
	root.remove_child(no_stack)
	check("no-stack exit disarms the query gate",
		Motor._no_stack_bodies == base_count, Motor._no_stack_bodies)
	no_stack.free()
	# Flight ground cache: floor plane, bat meta, physics frames
	# fill the cache and the hover spring holds height.
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	floor_shape.shape = box
	floor_shape.position.y = -0.5
	floor_body.add_child(floor_shape)
	root.add_child(floor_body)
	plain.global_position = Vector3(0, 5, 0)
	plain.set_meta("flight_height", 5.0)
	for i in 30:
		await physics_frame
	check("flight ground cached from ray",
		plain._flight_ground_valid
		and absf(plain._flight_ground_y) < 0.1,
		[plain._flight_ground_valid, plain._flight_ground_y])
	check("bat hovers at roost height",
		absf(plain.global_position.y - 5.0) < 0.6,
		plain.global_position.y)
	plain.remove_meta("flight_height")
	# Creature turn rates are one shared table, exact values.
	check("creature turn rates exact",
		Creature.TURN_RATES["rat"] == 18.0
		and Creature.TURN_RATES["beast"] == 7.0
		and Creature.TURN_RATES["wolf"] == 12.0
		and Creature.TURN_RATES.size() == 9,
		Creature.TURN_RATES)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

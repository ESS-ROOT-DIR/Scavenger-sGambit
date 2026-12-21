extends SceneTree
## Round sixty-nine (Micheal 2026-12-21 09:17 EST):
## Vex stuck in ground bouncing; cooked meat eaten
## if no bandages and under 50% HP; Act 2 lag.
const HealRules := preload("res://game/heal_rules.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func _box(pos: Vector3, size: Vector3, climbable: bool) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	if climbable:
		b.add_to_group("climbable")
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	b.add_child(cs)
	b.position = pos
	root.add_child(b)

func _init() -> void:
	# Meat law matrix.
	check("meat deep no bandage hot",
		HealRules.auto_heal_choice(0.49, 0, 1, true) == "cooked_meat")
	check("meat deep no bandage control",
		HealRules.auto_heal_choice(0.49, 0, 1, false) == "cooked_meat")
	check("meat moderate hot blocked",
		HealRules.auto_heal_choice(0.60, 0, 1, true) == "")
	check("bandage first deep hot",
		HealRules.auto_heal_choice(0.49, 1, 1, true) == "bandage")
	check("no meat no bandage deep",
		HealRules.auto_heal_choice(0.49, 0, 0, true) == "")
	# Rival floor-angle parity.
	for row in [["climber", 78.0], ["phantom", 76.0], ["shield", 75.0]]:
		var r: CharacterBody3D = load("res://game/rival.gd").new()
		r.setup("Pin", Color.WHITE, row[0])
		root.add_child(r)
		await physics_frame
		check("floor angle " + row[0],
			absf(rad_to_deg(r.floor_max_angle) - float(row[1])) < 0.1,
			rad_to_deg(r.floor_max_angle))
		r.queue_free()
		await physics_frame
	# Climbable-skip timeout: climber stuck against a
	# climbable wall the motor is not climbing must
	# unstick past 2.5 s, and must not unstick at 1.5 s
	# while the climb chance is still open.
	_box(Vector3(0, -0.5, 0), Vector3(40, 1, 40), false)
	_box(Vector3(0, 3, -1.2), Vector3(10, 6, 1), true)
	var vex: CharacterBody3D = load("res://game/rival.gd").new()
	vex.setup("Vex", Color.GREEN, "climber")
	root.add_child(vex)
	vex.global_position = Vector3(0, 0.1, 0)
	await physics_frame
	await physics_frame
	vex.brain.enabled = false
	vex.global_position = Vector3(0, 0.6, 0)
	vex.move_input = Vector2(0, -1)
	vex.brain._stuck_pos = vex.global_position
	vex.brain._stuck_time = 1.5
	vex.brain._unstick_time = 0.0
	vex.brain._execute_stuck(vex, Vector3(0, 0, -1), true,
		{"unstick_check": true, "delta": 0.016, "order": "main"})
	check("climb chance open at 1.5s",
		vex.brain._unstick_time <= 0.0, vex.brain._unstick_time)
	vex.brain._stuck_pos = vex.global_position
	vex.brain._stuck_time = 3.0
	vex.brain._execute_stuck(vex, Vector3(0, 0, -1), true,
		{"unstick_check": true, "delta": 0.016, "order": "main"})
	check("unstick fires past 2.5s not climbing",
		vex.brain._unstick_time > 0.0, vex.brain._unstick_time)
	# Far decision cadence: think_interval 0.5 brain
	# decides at most ~3 times in 60 physics frames;
	# near 0.1 brain decides every frame. Decision
	# counted by _decision_at advancing / last_intent
	# refresh is internal, so count via decision gate
	# state: far brain accumulates between decisions.
	var far_brain = vex.brain
	far_brain.enabled = true
	far_brain.think_interval = 0.5
	far_brain._decision_at = 0.0
	far_brain._decision_accum = 0.0
	var decisions := 0
	var last_at := -1.0
	for f in 60:
		await physics_frame
		if far_brain._decision_at != last_at:
			decisions += 1
			last_at = far_brain._decision_at
	check("far brain decides on interval",
		decisions >= 1 and decisions <= 4, decisions)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

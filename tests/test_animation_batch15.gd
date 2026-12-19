extends SceneTree
## Batch 15: crossing-bat sim at shipped hunt speed 4.5.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch15.gd

const Attacker := preload("res://addons/combat/attacker.gd")
const Health := preload("res://addons/combat/health.gd")
const Creature := preload("res://game/creature.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _bat(at: Vector3) -> Node3D:
	var bat: Node3D = Creature.new()
	bat.setup("bat")
	bat.position = at # parent is root; global_* errors off-tree
	root.add_child(bat)
	bat.brain.queue_free()
	bat.brain = null
	bat.set_physics_process(false)
	bat.set_process(false)
	return bat

func _player(at: Vector3, weapon_path: String) -> Dictionary:
	var body := CharacterBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 1
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.85
	body.add_child(shape)
	var health: Node = Health.new()
	health.name = "Health"
	health.max_health = 100.0
	health.health = 100.0
	health.team = "player"
	body.add_child(health)
	var attacker: Node3D = Attacker.new()
	attacker.name = "Attacker"
	attacker.position.y = 1.2
	attacker.weapon = load(weapon_path)
	body.add_child(attacker)
	body.position = at # parent is root; global_* errors off-tree
	root.add_child(body)
	return {"body": body, "attacker": attacker}

func _init() -> void:
	var ground := StaticBody3D.new()
	ground.collision_layer = 1
	var gshape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(80, 1, 80)
	gshape.shape = box
	gshape.position.y = -0.5
	ground.add_child(gshape)
	root.add_child(ground)
	var hunt_y: float = Creature.bat_flight_height(true)
	var speed := 4.5
	var dt := 1.0 / 60.0

	# Crossing melee: bat crosses 1.4m ahead, swing timed at center.
	for angle_deg in [90.0, 45.0, 135.0]:
		var bat := _bat(Vector3(1.4, hunt_y, -3.0))
		var player := _player(Vector3(0, 0, angle_deg), "res://data/weapons/sword.tres")
		bat.position = Vector3(1.4, hunt_y, angle_deg - 3.0) # pre-tree first pass
		await physics_frame
		await physics_frame
		var hp: float = bat.health
		var vel := Vector3(0, 0, speed)
		if angle_deg == 45.0:
			vel = Vector3(-speed * 0.7, 0, speed * 0.7)
		elif angle_deg == 135.0:
			vel = Vector3(speed * 0.7, 0, speed * 0.7)
		# Advance to swing moment: bat near center of arc.
		bat.global_position = Vector3(1.4, hunt_y, angle_deg) - vel * 0.6
		for i in 36:
			bat.global_position += vel * dt
			bat.velocity = Vector3.ZERO
			await physics_frame
		player.attacker.attack(Vector3.RIGHT)
		for i in 30:
			bat.global_position += vel * dt
			bat.velocity = Vector3.ZERO
			await physics_frame
		check("crossing bat melee hit %ddeg" % int(angle_deg),
			bat.health < hp, [hp, bat.health, bat.global_position])
		bat.queue_free()
		player.body.queue_free()
		await physics_frame

	# Crossing projectile with main-style lead aim.
	var bat2 := _bat(Vector3(8.0, hunt_y, 20.0))
	var archer := _player(Vector3(0, 0, 24.0), "res://data/weapons/bow.tres")
	bat2.global_position = Vector3(8.0, hunt_y, 20.0)
	await physics_frame
	await physics_frame
	var hp2: float = bat2.health
	var vel2 := Vector3(0, 0, speed)
	# Lead: aim where bat will be, like a player tracking it.
	var flight := 8.0 / 24.0
	var aim_at: Vector3 = bat2.global_position + vel2 * flight + Vector3(0, 0.8, 0)
	archer.attacker.attack(archer.attacker.lead(aim_at, archer.attacker.weapon))
	for i in 60:
		bat2.global_position += vel2 * dt
		bat2.velocity = Vector3.ZERO
		await physics_frame
	check("crossing bat projectile hit with lead", bat2.health < hp2,
		[hp2, bat2.health, bat2.global_position])

	# Wall still blocks projectile tolerance.
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var wshape := CollisionShape3D.new()
	var wbox := BoxShape3D.new()
	wbox.size = Vector3(0.5, 4.0, 6.0)
	wshape.shape = wbox
	wshape.position = Vector3(4.0, 2.0, 34.0)
	wall.add_child(wshape)
	root.add_child(wall)
	var bat3 := _bat(Vector3(8.0, hunt_y, 34.0))
	var archer3 := _player(Vector3(0, 0, 34.0), "res://data/weapons/bow.tres")
	bat3.global_position = Vector3(8.0, hunt_y, 34.0)
	await physics_frame
	await physics_frame
	var hp3: float = bat3.health
	archer3.attacker.attack(Vector3.RIGHT)
	for i in 60:
		bat3.global_position = Vector3(8.0, hunt_y, 34.0)
		bat3.velocity = Vector3.ZERO
		await physics_frame
	check("wall still blocks shot at bat", bat3.health == hp3,
		[hp3, bat3.health])

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

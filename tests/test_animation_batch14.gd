extends SceneTree
## Batch 14: simulated player swings at bat hunt height.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch14.gd

const Attacker := preload("res://addons/combat/attacker.gd")
const Health := preload("res://addons/combat/health.gd")
const Creature := preload("res://game/creature.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _make_bat(at: Vector3) -> Node3D:
	var bat: Node3D = Creature.new()
	bat.setup("bat")
	bat.position = at # parent is root; global_* errors off-tree
	root.add_child(bat)
	bat.brain.queue_free()
	bat.brain = null
	bat.set_physics_process(false)
	bat.set_process(false)
	return bat

func _make_player(at: Vector3, weapon_path: String) -> Dictionary:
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
	# Ground plane at y=0.
	var ground := StaticBody3D.new()
	ground.collision_layer = 1
	var gshape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60, 1, 60)
	gshape.shape = box
	gshape.position.y = -0.5
	ground.add_child(gshape)
	root.add_child(ground)

	# Melee swing at bat hunt height 1.6 above ground, 1.2m ahead.
	var bat := _make_bat(Vector3(1.2, Creature.bat_flight_height(true), 0))
	var player := _make_player(Vector3.ZERO, "res://data/weapons/sword.tres")
	await physics_frame
	await physics_frame
	var hp_before: float = bat.health
	player.attacker.attack(Vector3.RIGHT)
	for i in 30:
		await physics_frame
	check("melee swing hits bat at hunt height", bat.health < hp_before,
		[hp_before, bat.health, bat.global_position])

	# Fists, shorter reach.
	bat.global_position = Vector3(1.0, Creature.bat_flight_height(true), 0)
	bat.health = bat.max_health
	bat.velocity = Vector3.ZERO
	var fists := _make_player(Vector3(0, 0, 3), "res://data/weapons/fists.tres")
	bat.global_position = Vector3(1.0, Creature.bat_flight_height(true), 3)
	await physics_frame
	await physics_frame
	hp_before = bat.health
	fists.attacker.attack(Vector3.RIGHT)
	for i in 30:
		await physics_frame
	check("fists hit bat at hunt height", bat.health < hp_before,
		[hp_before, bat.health, bat.global_position])

	# Projectile at bat hunt height, aim lead like main _player_aim.
	bat.global_position = Vector3(6.0, Creature.bat_flight_height(true), 6)
	bat.health = bat.max_health
	bat.velocity = Vector3.ZERO
	var archer := _make_player(Vector3(0, 0, 6), "res://data/weapons/bow.tres")
	await physics_frame
	await physics_frame
	hp_before = bat.health
	var dir: Vector3 = archer.attacker.lead(
		bat.global_position + Vector3(0, 0.8, 0), archer.attacker.weapon)
	archer.attacker.attack(dir)
	for i in 60:
		bat.global_position = Vector3(6.0, Creature.bat_flight_height(true), 6)
		bat.velocity = Vector3.ZERO
		await physics_frame
	check("projectile hits bat at hunt height", bat.health < hp_before,
		[hp_before, bat.health, bat.global_position, dir])

	# Offset aim: arrow passes 0.6m under bat center, tolerance hits.
	bat.health = bat.max_health
	bat.velocity = Vector3.ZERO
	var archer2 := _make_player(Vector3(0, 0, 12), "res://data/weapons/bow.tres")
	await physics_frame
	hp_before = bat.health
	archer2.attacker.attack(Vector3.RIGHT)
	for i in 60:
		bat.global_position = Vector3(6.0, Creature.bat_flight_height(true), 12)
		bat.velocity = Vector3.ZERO
		await physics_frame
	check("projectile tolerance hits bat off aim line", bat.health < hp_before,
		[hp_before, bat.health])

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

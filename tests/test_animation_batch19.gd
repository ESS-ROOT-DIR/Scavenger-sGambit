extends SceneTree
## Batch 19 pins: dagger stab, no arc damage.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch19.gd

const Attacker := preload("res://addons/combat/attacker.gd")
const Health := preload("res://addons/combat/health.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _body(at: Vector3, team: String) -> Dictionary:
	var body := CharacterBody3D.new()
	body.collision_layer = 4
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
	health.team = team
	body.add_child(health)
	body.position = at # parent is root; global_* errors off-tree
	root.add_child(body)
	return {"body": body, "health": health}

func _init() -> void:
	var dagger: Resource = load("res://data/weapons/dagger.tres")
	check("dagger arc narrow", dagger.arc_degrees <= 40.0, dagger.arc_degrees)
	check("stab front hits", Attacker.melee_can_hit(Vector3.ZERO,
		Vector3(1.4, 0, 0), dagger.reach, dagger.arc_degrees, Vector3.RIGHT))
	check("stab side misses no arc damage", not Attacker.melee_can_hit(
		Vector3.ZERO, Vector3(0.8, 0, 1.2), dagger.reach,
		dagger.arc_degrees, Vector3.RIGHT))

	var ground := StaticBody3D.new()
	ground.collision_layer = 1
	var gshape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	gshape.shape = box
	gshape.position.y = -0.5
	ground.add_child(gshape)
	root.add_child(ground)
	var player := _body(Vector3.ZERO, "player")
	var attacker: Node3D = Attacker.new()
	attacker.position.y = 1.2
	attacker.weapon = dagger
	player.body.add_child(attacker)
	var front := _body(Vector3(1.4, 0, 0), "wild")
	var side := _body(Vector3(0.8, 0, 1.2), "wild")
	await physics_frame
	await physics_frame
	attacker.attack(Vector3.RIGHT)
	for i in 20:
		await physics_frame
	check("front target stabbed", front.health.health < 100.0, front.health.health)
	check("side target untouched", side.health.health == 100.0, side.health.health)
	var arc_nodes := 0
	for node in root.get_children():
		if node.name == "MeleeArc":
			arc_nodes += 1
	check("no arc vfx spawned", arc_nodes == 0, arc_nodes)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

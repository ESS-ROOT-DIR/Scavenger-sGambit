extends SceneTree
## Body collision vs damage hitbox (Micheal): separation a
## little bigger so rivals cannot run through the player,
## damage radius unchanged so visually-missing ammo misses,
## bats that come down are melee-hittable across heightmap
## slope, bats roosting high are not.
## Run: godot --headless --fixed-fps 60 -s tests/test_body_vs_damage.gd

const Attacker := preload("res://addons/combat/attacker.gd")
const Health := preload("res://addons/combat/health.gd")
const Creature := preload("res://game/creature.gd")
const BodyCollision := preload("res://game/body_collision.gd")
const Projectile := preload("res://addons/combat/projectile.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _make_body(at: Vector3, team: String) -> Dictionary:
	var body := CharacterBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 1
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = BodyCollision.DAMAGE_CAPSULE_RADIUS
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
	var attacker: Node3D = Attacker.new()
	attacker.name = "Attacker"
	attacker.position.y = 1.2
	body.add_child(attacker)
	body.position = at
	root.add_child(body)
	return {"body": body, "attacker": attacker, "health": health}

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

	# Separation is bigger than damage capsules touching, and
	# the damage capsule itself did not grow.
	check("separation bigger than capsule contact",
		BodyCollision.BODY_SEPARATION_DISTANCE > 0.7,
		BodyCollision.BODY_SEPARATION_DISTANCE)
	check("damage capsule radius unchanged",
		BodyCollision.DAMAGE_CAPSULE_RADIUS == 0.35)
	check("projectile tolerance is damage-sized, not body-sized",
		Projectile.DAMAGE_TOLERANCE <= 0.5
		and Projectile.DAMAGE_TOLERANCE < BodyCollision.BODY_SEPARATION_DISTANCE,
		Projectile.DAMAGE_TOLERANCE)

	# Rival running into the player gets pushed out to the
	# separation distance; player does not move.
	var player_pos := Vector3.ZERO
	var rival_pos := Vector3(0.4, 0, 0)
	rival_pos += BodyCollision.push_for(player_pos, rival_pos)
	check("rival separated to body distance",
		absf(rival_pos.length() - BodyCollision.BODY_SEPARATION_DISTANCE) < 0.001,
		rival_pos)
	check("exact overlap still separates",
		BodyCollision.push_for(player_pos, player_pos).length()
			>= BodyCollision.BODY_SEPARATION_DISTANCE - 0.001)
	check("body already clear is not pushed",
		BodyCollision.push_for(player_pos, Vector3(2, 0, 0)) == Vector3.ZERO)
	check("jumping over a body passes through vertically",
		BodyCollision.push_for(player_pos, Vector3(0.2, 2.0, 0)) == Vector3.ZERO)

	# Projectile near miss: arrow passes 0.8m to the side of
	# the target center, inside separation distance, outside
	# damage tolerance. No damage.
	var target := _make_body(Vector3(6, 0, 0), "rival")
	var shooter := _make_body(Vector3(0, 0, 0.8), "player")
	shooter.attacker.weapon = load("res://data/weapons/bow.tres")
	await physics_frame
	await physics_frame
	shooter.attacker.attack(Vector3.RIGHT)
	for i in 60:
		await physics_frame
	check("near-miss ammo does no damage",
		target.health.health == 100.0, target.health.health)

	# Positive control: same shot on line hits.
	var shooter2 := _make_body(Vector3(0, 0, 6), "player")
	var target2 := _make_body(Vector3(6, 0, 6), "rival")
	shooter2.attacker.weapon = load("res://data/weapons/bow.tres")
	await physics_frame
	await physics_frame
	shooter2.attacker.attack(Vector3.RIGHT)
	for i in 60:
		await physics_frame
	check("on-line ammo hits", target2.health.health < 100.0,
		target2.health.health)

	# Bat come down to hunt height on higher ground: player
	# stands 2.8m below the bat's ground, bat origin is
	# ground + 1.2 hunt height. Short dagger melee must land
	# (vertical tolerance and query sphere both used to miss).
	var bat: Node3D = Creature.new()
	bat.setup("bat")
	root.add_child(bat)
	if bat.brain:
		bat.brain.queue_free()
		bat.brain = null
	bat.set_physics_process(false)
	bat.set_process(false)
	var swordsman := _make_body(Vector3(0, 0, 12), "player")
	swordsman.attacker.weapon = load("res://data/weapons/stone_dagger.tres")
	bat.global_position = Vector3(1.2, 2.8 + Creature.bat_flight_height(true), 12)
	await physics_frame
	await physics_frame
	var hp_before: float = bat.health
	swordsman.attacker.attack(Vector3.RIGHT)
	for i in 30:
		bat.global_position = Vector3(1.2, 2.8 + Creature.bat_flight_height(true), 12)
		bat.velocity = Vector3.ZERO
		await physics_frame
	check("melee hits descended bat across slope",
		bat.health < hp_before, [hp_before, bat.health, bat.global_position])

	# Bat roosting high stays unreachable by melee.
	bat.health = bat.max_health
	var se: Node = bat.get_node_or_null("StatusEffects")
	if se:
		se.queue_free() # clear bleed tick from the slope hit
	bat.global_position = Vector3(1.2, Creature.bat_flight_height(false), 12)
	await physics_frame
	await physics_frame
	hp_before = bat.health
	swordsman.attacker.attack(Vector3.RIGHT)
	for i in 30:
		bat.global_position = Vector3(1.2, Creature.bat_flight_height(false), 12)
		bat.velocity = Vector3.ZERO
		await physics_frame
	check("melee cannot hit roosting bat",
		bat.health == hp_before, [hp_before, bat.health])

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

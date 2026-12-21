extends SceneTree
## Round eighty-seven (Micheal 2026-12-21 15:26 EST):
## deer/boar unseen, rival brains combos, rivals do
## little damage to each other. Root: one shared
## "rival" team label, weapon delivery skips same
## team. Unique team per rival; split dash/jump kit
## clocks; combo seam (Vulcan bomb then blast off,
## Vesta sky attack, synergy-armed follow-ups).
const Kit := preload(
	"res://addons/rival_class_abilities/rival_class_abilities.gd")
const TeamSynergy := preload("res://game/team_synergy.gd")
const Attacker := preload("res://addons/combat/attacker.gd")
const Health := preload("res://addons/combat/health.gd")
const GameClock := preload(
	"res://addons/game_clock/game_clock.gd")

var failures := 0
func check(n: String, ok: bool, d: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + n
		+ ("" if ok else " " + str(d)))
	if not ok: failures += 1

class FakeHealth:
	extends RefCounted
	var health := 100.0
	var max_health := 100.0
	var invulnerable := false
	var team := "rival:Bram"
	var hits: Array = []
	func add_bubble_no_regen(_a: float, _s: String = "") -> void:
		pass
	func take_hit(hit: Dictionary) -> void:
		hits.append(hit)
		health -= float(hit.get("damage", 0.0))

class FakeBody:
	extends CharacterBody3D
	var alive := true
	var rival_name := "Bram"
	var facing := Vector3(0, 0, -1)
	var health_node := FakeHealth.new()

func fake_at(x: float, level: int) -> FakeBody:
	var b := FakeBody.new()
	root.add_child(b)
	b.position = Vector3(x, 0, 0)
	b.set_meta("level", level)
	return b

func _init() -> void:
	# Team labels: unique per rival, friend on player.
	check("unique rival teams",
		TeamSynergy.rival_team("enemy", "Vex")
			!= TeamSynergy.rival_team("enemy", "Bram")
		and TeamSynergy.rival_team("friendly", "Iris")
			== "player")
	# Weapon delivery rival -> rival now lands.
	var ground := StaticBody3D.new()
	ground.collision_layer = 1
	var gs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(80, 1, 80)
	gs.shape = box
	gs.position.y = -0.5
	ground.add_child(gs)
	root.add_child(ground)
	var bodies: Array = []
	for spec in [[0.0, TeamSynergy.rival_team("enemy", "Bram")],
			[1.6, TeamSynergy.rival_team("enemy", "Vex")]]:
		var body := CharacterBody3D.new()
		body.collision_layer = 4
		var shape := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.35
		cap.height = 1.7
		shape.shape = cap
		shape.position.y = 0.85
		body.add_child(shape)
		var health: Node = Health.new()
		health.name = "Health"
		health.max_health = 100000.0
		health.health = 100000.0
		health.team = spec[1]
		body.add_child(health)
		body.position = Vector3(spec[0], 0, 0)
		root.add_child(body)
		bodies.append({"body": body, "health": health})
	var attacker: Node3D = Attacker.new()
	attacker.position.y = 1.2
	bodies[0].body.add_child(attacker)
	attacker.weapon = load("res://data/weapons/sword.tres")
	await physics_frame
	await physics_frame
	for i in 180:
		attacker.attack(Vector3.RIGHT)
		await physics_frame
	check("rival weapon hits rival",
		float(bodies[1].health.health) < 100000.0,
		bodies[1].health.health)
	# Friendly control: same player team, no hit.
	bodies[1].health.team = "player"
	bodies[0].health.team = "player"
	for i in 400:
		await physics_frame
	var hp_before := float(bodies[1].health.health)
	for i in 120:
		attacker.attack(Vector3.RIGHT)
		await physics_frame
	check("friendly spares friendly",
		float(bodies[1].health.health) == hp_before,
		[hp_before, bodies[1].health.health])
	# Vulcan combo: bomb arms rocket, split clocks let
	# rocket fire while jump clock still runs.
	var vulcan := fake_at(0.0, 5)
	var foe := fake_at(5.0, 5)
	var hooks := {
		"foe_candidates": func(_r: Node3D) -> Array:
			return [foe],
		"ally_candidates": func(_r: Node3D) -> Array:
			return [],
		"disposition": func(_r: Node3D) -> String:
			return "enemy",
		"parent": root,
		"ground": func(d: Vector3) -> Vector3:
			return Vector3(d.x, 0.0, d.z),
	}
	Kit.fire(vulcan, "bomber", hooks)
	check("bomb fired arms rocket combo",
		str(vulcan.get_meta("kit_last_action", ""))
			== "big_bomb"
		and str(vulcan.get_meta("combo_next", ""))
			== "rocket"
		and float(vulcan.get_meta("kit_jump_cd", 0.0)) > 0.0
		and float(vulcan.get_meta("kit_dash_cd", 0.0)) <= 0.0,
		[vulcan.get_meta("kit_last_action", ""),
			vulcan.get_meta("combo_next", "")])
	vulcan.set_meta("combo_at", GameClock.now() - 1.0)
	foe.position = Vector3(2.0, 0, 0)
	Kit.fire(vulcan, "bomber", hooks)
	check("rocket blast off combo step",
		str(vulcan.get_meta("kit_last_action", ""))
			== "rocket" and vulcan.velocity.y > 0.0
		and vulcan.velocity.x < 0.0,
		[vulcan.get_meta("kit_last_action", ""),
			vulcan.velocity])
	# Vesta ascension + sky beam/mend.
	var vesta := fake_at(0.0, 5)
	vesta.health_node.team = "rival:Sable"
	var foe2 := fake_at(6.0, 5)
	var ally := fake_at(3.0, 5)
	ally.health_node.health = 50.0
	var hooks2 := {
		"foe_candidates": func(_r: Node3D) -> Array:
			return [foe2],
		"ally_candidates": func(_r: Node3D) -> Array:
			return [ally],
		"disposition": func(_r: Node3D) -> String:
			return "enemy",
		"parent": root,
		"ground": func(d: Vector3) -> Vector3:
			return Vector3(d.x, 0.0, d.z),
	}
	Kit.fire(vesta, "healer", hooks2)
	check("vesta ascends rival side",
		str(vesta.get_meta("kit_last_action", ""))
			== "ascension"
		and float(vesta.get_meta("ascent_until", 0.0))
			> GameClock.now()
		and vesta.health_node.invulnerable,
		vesta.get_meta("kit_last_action", ""))
	vesta.position.y = 5.0
	Kit.tick_sky(vesta, hooks2, 0.016)
	check("sky beam hits foe mends ally",
		foe2.health_node.hits.size() > 0
		and ally.health_node.health > 50.0,
		[foe2.health_node.hits.size(),
			ally.health_node.health])
	print("failures: ", failures)
	quit(1 if failures else 0)

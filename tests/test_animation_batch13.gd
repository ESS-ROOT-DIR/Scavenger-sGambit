extends SceneTree
## Batch 13 pins: bat flight height, beast ridge melee, claw cooldown.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch13.gd

const Attacker := preload("res://addons/combat/attacker.gd")
const Creature := preload("res://game/creature.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Bat roost vs hunt heights.
	check("bat roosts high by day", Creature.bat_flight_height(false) >= 4.0)
	# Descended combat height inside the Brain vertical move
	# gate (0.5), so a fighting bat settles in melee range.
	check("bat hunts low at night", Creature.bat_flight_height(true) <= 0.5
		and Creature.bat_flight_height(true) > 0.0)

	# Beast ridge melee: claws reach 1.8, arc default.
	var claws: Resource = load("res://data/weapons/claws.tres")
	var from := Vector3(0, 3.0, 0)
	var below := Vector3(1.0, 0.6, 0)
	check("bite lands on target below ridge",
		Attacker.melee_can_hit(from, below, claws.reach, 120.0, Vector3.RIGHT),
		[from, below])
	check("bite lands on target above ridge",
		Attacker.melee_can_hit(Vector3(0, 0.6, 0), Vector3(1.0, 3.0, 0), claws.reach, 120.0, Vector3.RIGHT))
	check("bite misses out of horizontal reach",
		not Attacker.melee_can_hit(from, Vector3(4.0, 3.0, 0),
			claws.reach, 120.0, Vector3.RIGHT))
	check("bite misses far below",
		not Attacker.melee_can_hit(from, Vector3(1.0, -3.0, 0),
			claws.reach, 120.0, Vector3.RIGHT))
	check("bite misses behind arc",
		not Attacker.melee_can_hit(from, Vector3(-1.0, 3.0, 0),
			claws.reach, 90.0, Vector3.RIGHT))

	# Claw cooldown: attack, immediate re-attack refused, ready after.
	var body := CharacterBody3D.new()
	root.add_child(body)
	var attacker: Node3D = Attacker.new()
	attacker.weapon = claws
	body.add_child(attacker)
	await process_frame
	check("first claw attack fires", attacker.attack(Vector3.RIGHT))
	check("claw cooldown blocks instant re-attack",
		not attacker.attack(Vector3.RIGHT) and not attacker.ready_to_attack())
	attacker._physics_process(claws.cooldown + 0.01)
	check("claw ready after cooldown", attacker.ready_to_attack())
	check("second claw attack fires", attacker.attack(Vector3.RIGHT))
	check("contact delay inside cooldown",
		Attacker.contact_delay(claws) > 0.0
		and Attacker.contact_delay(claws) < claws.cooldown,
		Attacker.contact_delay(claws))

	# Hero port: Bear Bite secondary, separate cooldown from claws.
	var bite: Resource = load("res://data/weapons/bear_bite.tres")
	check("bear bite hero values", bite.damage == 18.0
		and bite.cooldown == 4.0 and bite.reach == 1.8,
		[bite.damage, bite.cooldown, bite.reach])
	attacker.secondary_weapon = bite
	attacker._physics_process(10.0)
	check("bite fires while claws ready", attacker.attack_secondary(Vector3.RIGHT))
	check("bite cooldown separate, claws still fire",
		attacker.attack(Vector3.RIGHT)
		and not attacker.ready_to_attack_secondary())
	attacker._physics_process(1.3)
	check("claws back before bite", attacker.ready_to_attack()
		and not attacker.ready_to_attack_secondary())
	attacker._physics_process(3.0)
	check("bite ready after 4s", attacker.ready_to_attack_secondary())

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

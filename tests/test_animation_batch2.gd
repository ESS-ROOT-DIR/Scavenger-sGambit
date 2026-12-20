extends SceneTree
## Animation batch 2 pins: melee sector arcs, contact timing,
## player death fall wiring.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch2.gd

const Attacker := preload("res://addons/combat/attacker.gd")
const MeleeArc := preload("res://addons/combat/melee_arc.gd")
const Health := preload("res://addons/combat/health.gd")
const LimbAnim := preload("res://addons/anim/limb_anim.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _body(at: Vector3, team: String) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	body.position = at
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
	health.team = team
	body.add_child(health)
	root.add_child(body)
	return body

func _init() -> void:
	var sword: Resource = load("res://data/weapons/sword.tres")
	var greatsword: Resource = load("res://data/weapons/greatsword.tres")
	var dagger: Resource = load("res://data/weapons/dagger.tres")
	var bow: Resource = load("res://data/weapons/bow.tres")

	# Contact delay: melee delayed, projectile instant, heavy slowest.
	check("contact delay sword positive", Attacker.contact_delay(sword) > 0.05,
		Attacker.contact_delay(sword))
	check("contact delay greatsword slower than sword",
		Attacker.contact_delay(greatsword) > Attacker.contact_delay(sword),
		[Attacker.contact_delay(greatsword), Attacker.contact_delay(sword)])
	check("contact delay dagger faster than sword",
		Attacker.contact_delay(dagger) < Attacker.contact_delay(sword))
	check("contact delay projectile zero", Attacker.contact_delay(bow) == 0.0)

	# Arc geometry matches weapon data.
	var arc: Node3D = MeleeArc.new()
	root.add_child(arc)
	arc.setup(greatsword, Vector3(0, 0, -1), 1.0, 0.3)
	check("arc radius matches reach", arc.radius == float(greatsword.reach), arc.radius)
	check("arc angle matches arc_degrees", arc.arc_degrees == float(greatsword.arc_degrees),
		arc.arc_degrees)
	check("arc mesh built", arc.mesh != null)
	var yaw_before: float = arc.rotation.y
	arc._process(0.1)
	check("arc sweeps", arc.rotation.y > yaw_before, [yaw_before, arc.rotation.y])
	arc.queue_free()

	# Integration: damage waits for contact frame, arc spawns.
	var attacker_body := _body(Vector3.ZERO, "player")
	var target := _body(Vector3(0, 0, -1.5), "rival")
	var attacker: Node3D = Attacker.new()
	attacker.name = "Attacker"
	attacker.position.y = 1.2
	attacker.weapon = sword
	attacker_body.add_child(attacker)
	await physics_frame
	await physics_frame
	var hp_before: float = target.get_node("Health").health
	var fired: bool = attacker.attack(Vector3(0, 0, -1))
	check("attack accepted", fired)
	check("no damage at attack start",
		target.get_node("Health").health == hp_before,
		target.get_node("Health").health)
	var arc_found := false
	for node in root.get_children():
		if node.name == "MeleeArc":
			arc_found = true
	check("melee arc spawned", arc_found)
	var frames := 0
	while target.get_node("Health").health == hp_before and frames < 60:
		await physics_frame
		frames += 1
	check("damage lands at contact frame",
		target.get_node("Health").health < hp_before,
		[target.get_node("Health").health, frames])
	check("contact not instant", frames >= 3, frames)
	check("cooldown still running after contact", not attacker.ready_to_attack())

	# Player death fall: anim fall hides after duration, reset restores.
	var player := CharacterBody3D.new()
	root.add_child(player)
	var rig := Node3D.new()
	player.add_child(rig)
	var anim: Node = LimbAnim.new()
	anim.name = "LimbAnim"
	anim.body = player
	anim.rig = rig
	player.add_child(anim)
	anim._process(1.0 / 60.0)
	anim.start_death_fall(0.6)
	check("player death fall visible at start", player.visible)
	anim._process(0.3)
	check("player death fall mid-fall rotated", rig.rotation.x < -0.5, rig.rotation.x)
	anim._process(0.35)
	check("player death fall hides after", not player.visible)
	player.visible = true
	anim.reset_pose()
	check("player reset_pose restores", absf(rig.rotation.x) < 0.001, rig.rotation.x)

	# Main wiring pins by source: died routes to fall handler.
	var main_src := FileAccess.get_file_as_string("res://game/main.gd")
	check("player died routes to fall handler",
		main_src.contains("_player_health.died.connect(_on_player_died)"))
	check("player fall delays end_run",
		main_src.contains("anim.start_death_fall(0.6)")
		and main_src.contains("create_timer(0.65, false)"))
	check("reset restores player physics",
		main_src.contains("_player.set_physics_process(true)"))

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

extends SceneTree
## Hyperion chakram slow (Micheal 2026-12-18): every hit
## slows movement 20% for 0.5 seconds, stacking. Each stack
## is its own 0.5s timer multiplying movement by 0.8.
const Projectile := preload("res://addons/combat/projectile.gd")
const Health := preload("res://addons/combat/health.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name +
		("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func make_body(pos: Vector3, team: String) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	body.position = pos
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.85
	body.add_child(shape)
	var health: Node = Health.new()
	health.name = "Health"
	health.max_health = 1000.0
	health.team = team
	body.add_child(health)
	root.add_child(body)
	return body

func stacks(body: Node) -> Array:
	return body.get_meta("chakram_slow_stacks", [])

func _init() -> void:
	await process_frame
	check("slow constants 20 percent 0.5s",
		is_equal_approx(Projectile.CHAKRAM_SLOW_MULT, 0.8)
		and is_equal_approx(Projectile.CHAKRAM_SLOW_TIME, 0.5))
	var player := make_body(Vector3.ZERO, "player")
	var foe := make_body(Vector3(0, 0, -6), "enemy")
	var friend := make_body(Vector3(0, 0, -9), "player")
	await physics_frame
	var weapon: Resource = load("res://data/weapons/iron_chakram.tres")
	var shot: Node3D = Projectile.new()
	shot.setup(weapon, Vector3(0, 0, -1), player, "player", 1.0)
	root.add_child(shot)
	shot.global_position = Vector3(0, 1.2, 0)
	# Two connected hits stack: outbound, then a second throw
	# landing while the first stack still lives.
	check("first hit damages", shot._damage_body(foe, foe.global_position))
	check("one stack after one hit", stacks(foe).size() == 1,
		stacks(foe))
	shot._hit_this_pass.clear()
	check("second hit damages", shot._damage_body(foe, foe.global_position))
	check("stacks accumulate", stacks(foe).size() == 2, stacks(foe))
	# Same-team body never takes the hit or the slow.
	check("friend not hit", not shot._damage_body(friend, friend.global_position)
		and stacks(friend).is_empty())
	# Two fresh stacks: movement x0.64, still live at 0.4s,
	# both expired just past 0.5s.
	var mult := Projectile.tick_chakram_slow(foe, 0.4)
	check("two stacks move 0.64x", is_equal_approx(mult, 0.64)
		and stacks(foe).size() == 2, [mult, stacks(foe)])
	mult = Projectile.tick_chakram_slow(foe, 0.11)
	check("stacks expire after 0.5s", is_equal_approx(mult, 1.0)
		and stacks(foe).is_empty(), [mult, stacks(foe)])
	# Independent timers: a stack applied 0.3s later outlives
	# the first by that much.
	Projectile.apply_chakram_slow(foe)
	Projectile.tick_chakram_slow(foe, 0.3)
	Projectile.apply_chakram_slow(foe)
	mult = Projectile.tick_chakram_slow(foe, 0.21)
	check("older stack expires first", is_equal_approx(mult, 0.8)
		and stacks(foe).size() == 1, [mult, stacks(foe)])
	# Dodge and invulnerable: never touched, no slow.
	foe.set_meta("chakram_slow_stacks", [])
	foe.get_node("Health").dodge_chance = 1.0
	shot._hit_this_pass.clear()
	shot._damage_body(foe, foe.global_position)
	check("dodged hit no slow", stacks(foe).is_empty(), stacks(foe))
	foe.get_node("Health").dodge_chance = 0.0
	foe.get_node("Health").invulnerable = true
	shot._hit_this_pass.clear()
	shot._damage_body(foe, foe.global_position)
	check("invulnerable hit no slow", stacks(foe).is_empty(), stacks(foe))
	# Live main consumption: rival velocity and player
	# slow_mult both take the stack multiplier.
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 0
	main._reset_run(false)
	main._start_run("starfall")
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	var rival: Node3D = main._rivals[0]
	rival.velocity = Vector3(10, 0, 0)
	Projectile.apply_chakram_slow(rival)
	Projectile.apply_chakram_slow(rival)
	Projectile.apply_chakram_slow(main._player)
	main._tick_creatures(0.1)
	check("live rival slowed 0.64x",
		is_equal_approx(rival.velocity.x, 6.4), rival.velocity)
	check("live player slowed 0.8x",
		is_equal_approx(main._player.slow_mult, 0.8),
		main._player.slow_mult)
	print("FAILURES ", failures)
	quit(1 if failures else 0)

extends SceneTree
## Rival cadence, permanent (Micheal 2026-12-19: "Tank hit
## me as fast as a dagger would. 371 damage in seconds.").
## Behavior, not constants: a Brain calls attack() /
## attack_farm() every physics frame, so this pin does the
## same and counts real swings and real HP lost. The 371
## root: attack_farm reset the attack wait to zero, so a
## rival farming a node beside the player cleaved at frame
## rate. Farm interval must govern, rival -20% included.
const Attacker := preload("res://addons/combat/attacker.gd")
const Health := preload("res://addons/combat/health.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1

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
	health.max_health = 100000.0
	health.health = 100000.0
	health.team = team
	body.add_child(health)
	body.position = at
	root.add_child(body)
	return {"body": body, "health": health}

## Count swings over `frames` physics frames while calling
## attack() every frame, exactly like a Brain in reach.
func _swings(attacker: Node3D, frames: int) -> int:
	var count := [0]
	var on_attacked := func(_w: Resource) -> void: count[0] += 1
	attacker.attacked.connect(on_attacked)
	for i in frames:
		attacker.attack(Vector3.RIGHT)
		await physics_frame
	attacker.attacked.disconnect(on_attacked)
	return count[0]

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
	var rival := _body(Vector3.ZERO, "enemy")
	var player := _body(Vector3(1.6, 0, 0), "player")
	var attacker: Node3D = Attacker.new()
	attacker.position.y = 1.2
	# Rival law: base attack speed -20% (cooldown x1.25),
	# set by main _apply_rival_mobility / rival tick.
	attacker.base_cooldown_mult = 1.25
	rival.body.add_child(attacker)
	await physics_frame
	await physics_frame

	# Tank tiers over 10 s of frame-rate attack calls:
	# fists 0.5625, wooden 0.625, sword 0.5, greatsword
	# 1.375. Counts +-1 for frame phase, never dagger rate.
	var tiers := {
		"fists": [17, 19], "wooden_sword": [15, 17],
		"sword": [19, 21], "greatsword": [7, 8],
	}
	for title in tiers:
		attacker.weapon = load("res://data/weapons/%s.tres" % title)
		attacker.set("_wait", 0.0)
		var n := await _swings(attacker, 600)
		var want: Array = tiers[title]
		check("rival %s cadence 10s" % title,
			n >= int(want[0]) and n <= int(want[1]), n)
	# Dagger identity stays dagger-fast (positive control:
	# the counter can see fast when fast is legal).
	attacker.weapon = load("res://data/weapons/dagger.tres")
	attacker.set("_wait", 0.0)
	var dagger_n := await _swings(attacker, 600)
	check("rival dagger identity fast", dagger_n >= 70, dagger_n)
	# Player positive control: no rival slow, greatsword
	# swings more often than the rival tank's 7-8.
	attacker.base_cooldown_mult = 1.0
	attacker.weapon = load("res://data/weapons/greatsword.tres")
	attacker.set("_wait", 0.0)
	var player_n := await _swings(attacker, 600)
	check("player greatsword faster than rival", player_n >= 9,
		player_n)
	attacker.base_cooldown_mult = 1.25

	# Weapon swap never resets the wait: greatsword swing,
	# instant swap to dagger, dagger must wait it out.
	attacker.weapon = load("res://data/weapons/greatsword.tres")
	attacker.set("_wait", 0.0)
	check("swap test first swing fires",
		attacker.attack(Vector3.RIGHT))
	attacker.weapon = load("res://data/weapons/dagger.tres")
	check("swap to dagger does not reset wait",
		not attacker.attack(Vector3.RIGHT))

	# Secondary (crafted axe) gated by its own rival wait
	# 0.6 x 1.25 = 0.75: ~13-14 in 10 s, not frame rate.
	attacker.secondary_weapon = load("res://data/weapons/axe.tres")
	attacker.set("_secondary_wait", 0.0)
	var sec_count := [0]
	var on_sec := func(_w: Resource) -> void: sec_count[0] += 1
	attacker.attacked.connect(on_sec)
	for i in 600:
		attacker.attack_secondary(Vector3.RIGHT)
		await physics_frame
	attacker.attacked.disconnect(on_sec)
	check("rival secondary axe cadence 10s",
		sec_count[0] >= 12 and sec_count[0] <= 14, sec_count[0])

	# The 371: rival farming beside the player. Brain calls
	# attack_farm every physics frame; farm interval (axe
	# effective 0.75 x 0.8 = 0.6) must govern the cleave.
	# Two seconds of frame-rate farm calls: a handful of
	# axe hits, never hundreds of damage.
	attacker.weapon = load("res://data/weapons/axe.tres")
	attacker.set("_wait", 0.0)
	player.health.health = 100000.0
	var farm_count := [0]
	var on_farm := func(_w: Resource) -> void: farm_count[0] += 1
	attacker.attacked.connect(on_farm)
	for i in 120:
		attacker.attack_farm(Vector3.RIGHT,
			attacker.effective_cooldown() * 0.8,
			Vector3(1.6, 1.0, 0))
		await physics_frame
	attacker.attacked.disconnect(on_farm)
	# Let the last contact frame land.
	for i in 30:
		await physics_frame
	var farm_damage: float = 100000.0 - player.health.health
	check("farm cleave swings governed", farm_count[0] <= 5,
		farm_count[0])
	check("farm cleave damage bounded 2s", farm_damage < 60.0,
		farm_damage)
	check("farm cleave still hits", farm_damage > 0.0,
		farm_damage)
	# Combat swing right after a farm swing waits too:
	# one clock, no farm/combat alternation bypass.
	attacker.set("_wait", 0.0)
	check("farm swing fires", attacker.attack_farm(Vector3.RIGHT,
		attacker.effective_cooldown() * 0.8, Vector3(1.6, 1.0, 0)))
	check("combat attack after farm waits",
		not attacker.attack(Vector3.RIGHT))
	check("second farm swing immediate refused",
		not attacker.attack_farm(Vector3.RIGHT,
			attacker.effective_cooldown() * 0.8,
			Vector3(1.6, 1.0, 0)))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

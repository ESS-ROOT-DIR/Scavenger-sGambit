extends SceneTree
## Round fifty-six (Micheal 2026-12-20 11:15 EST):
## "still have characters bouncing around but now
## they're like half floating through the ground."
## 11:19: Zephyr landing slam damage 3x double-jump
## height, 5x higher, bleed removed but damage stays.
const SlopePlant := preload(
	"res://addons/slope_plant/slope_plant.gd")
const Motor := preload(
	"res://addons/hero_controller/hero_motor_3d.gd")
var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	_run.call_deferred()
func _run() -> void:
	await process_frame
	# Stick velocity: steep downhill tracks drop rate,
	# flat and uphill keep the gentle snap press.
	var steep := Vector3(sin(deg_to_rad(60.0)), 
		cos(deg_to_rad(60.0)), 0).normalized()
	# Normal tilts +x, so downhill is +x.
	var down_vy := SlopePlant.stick_vy(
		Vector3(6, 0, 0), steep)
	check("steep downhill stick tracks drop",
		down_vy < -5.0, down_vy)
	check("flat stick is snap press",
		SlopePlant.stick_vy(Vector3(6, 0, 0),
			Vector3.UP) == -0.5)
	check("uphill stick is snap press",
		SlopePlant.stick_vy(Vector3(-6, 0, 0),
			steep) == -0.5)
	check("stick capped",
		SlopePlant.stick_vy(Vector3(60, 0, 0),
			steep) >= -14.0)
	# Penetration geometry and plant feet pivot.
	check("flat penetration zero",
		SlopePlant.penetration(Vector3.UP) == 0.0)
	var pen60 := SlopePlant.penetration(steep)
	check("60deg penetration about 0.26",
		pen60 > 0.2 and pen60 < 0.32, pen60)
	var planted: Dictionary = SlopePlant.plant(
		steep, 0.0, true)
	var feet: Vector3 = planted["offset"] \
		+ planted["basis"] * Vector3(0, -0.85, 0)
	check("plant feet stay over origin lifted",
		absf(feet.x) < 0.001 and absf(feet.z) < 0.001
		and feet.y > 0.05 and feet.y < 0.2, feet)
	var up_tilted: Vector3 = planted["basis"] * Vector3.UP
	check("plant tilts toward slope normal",
		up_tilted.x > 0.3 and up_tilted.y < 0.95,
		up_tilted)
	var flat_plant: Dictionary = SlopePlant.plant(
		Vector3.UP, 0.0, true)
	check("flat plant plain",
		flat_plant["offset"] == Vector3(0, 0.85, 0))
	var air_plant: Dictionary = SlopePlant.plant(
		steep, 0.0, false)
	check("airborne plant plain",
		air_plant["offset"] == Vector3(0, 0.85, 0))
	# Motor downhill on a smooth 60 degree ramp: glued,
	# no porpoise airborne frames, no dy spikes.
	var ramp := StaticBody3D.new()
	ramp.collision_layer = 1
	var rs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 20)
	rs.shape = box
	rs.position.y = -0.5
	ramp.add_child(rs)
	ramp.rotation_degrees.z = -60.0
	root.add_child(ramp)
	var body: CharacterBody3D = Motor.new()
	body.feel = preload(
		"res://addons/hero_controller/hero_feel.gd").new()
	body.feel.max_slope_degrees = 75.0
	var ab = load(
		"res://addons/hero_controller/abilities.gd").new()
	ab.can_climb = false
	body.abilities = ab
	var sh := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.7
	sh.shape = cap
	sh.position.y = 0.85
	body.add_child(sh)
	body.collision_layer = 4
	body.collision_mask = 1
	root.add_child(body)
	body.global_position = Vector3(-4, 7.2, 0)
	var airborne := 0
	var max_dy := 0.0
	var prev_y := body.global_position.y
	for i in 120:
		body.move_input = Vector2(1, 0)
		await physics_frame
		if i > 30:
			if not body.is_on_floor():
				airborne += 1
			max_dy = maxf(max_dy,
				absf(body.global_position.y - prev_y))
		prev_y = body.global_position.y
	check("downhill ramp glued no porpoise",
		airborne < 10, airborne)
	check("downhill ramp no dy spikes",
		max_dy < 0.25, max_dy)
	body.queue_free()
	ramp.queue_free()
	await process_frame
	# Zephyr slam: damage 3x/5x, no bleed, both sides.
	var scene: PackedScene = load("res://game/main.tscn")
	var main: Node = scene.instantiate()
	root.add_child(main)
	await process_frame
	main._transition_stage = -1
	main.build_act(0)
	await physics_frame
	main._class_id = "climber"
	main._player.set_class("climber")
	main._started = true
	main._transition_stage = -1
	main._level = 5
	check("zephyr mult double jump height 3",
		main._zephyr_landing_mult(1.5) == 3.0)
	check("zephyr mult higher drop 5",
		main._zephyr_landing_mult(3.0) == 5.0)
	var dagger: Resource = load(
		"res://data/weapons/iron_dagger.tres").duplicate()
	dagger.damage_variance = 0.0
	main._abilities.weapons.append(dagger)
	main._equipped = dagger
	if main._abilities.get("crit_chance") != null:
		main._abilities.crit_chance = 0.0
	var foe: Node3D = main._rivals[0]
	foe.global_position = main._player.global_position \
		+ Vector3(1.5, 0, 0)
	foe.health_node.max_health = 1000.0
	foe.health_node.health = 1000.0
	foe.health_node.armor = 0.0
	foe.health_node.shield = 0.0
	main._player.air_jump_used = true
	main._zephyr_landing_slam(1.5)
	check("player 3x slam damage lands",
		foe.health_node.health < 1000.0 - 20.0,
		foe.health_node.health)
	var se: Node = foe.get_node_or_null("StatusEffects")
	check("player slam no bleed",
		se == null
		or float(se._dps.get("bleed", 0.0)) == 0.0,
		se._dps if se else "none")
	# Rival Vex slam parity on the player.
	var vex: Node3D = main._rivals[1]
	vex.set_meta("level", 5)
	vex.global_position = main._player.global_position \
		+ Vector3(1.0, 0, 0)
	var php_before: float = main._player_health.health
	main._rival_zephyr_landing_slam(vex, 3.0)
	check("rival 5x slam damage lands",
		main._player_health.health < php_before,
		[php_before, main._player_health.health])
	var pse: Node = main._player.get_node_or_null(
		"StatusEffects")
	check("rival slam no bleed",
		pse == null
		or float(pse._dps.get("bleed", 0.0)) == 0.0,
		pse._dps if pse else "none")
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

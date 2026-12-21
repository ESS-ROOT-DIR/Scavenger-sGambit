extends SceneTree
## Round seventy-five (Micheal 2026-12-21 11:22 EST):
## all classes character facing, not camera facing,
## for dashes, jumps and abilities.

var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	# Character faces -x. Camera and stick both say
	# other directions; neither may steer the dash.
	var Player := load("res://game/player.gd")
	var p: Node3D = Player.new()
	root.add_child(p)
	p.facing_yaw = PI / 2.0
	p.move_yaw = 0.0
	p.move_input = Vector2(1, -1)
	p.press_dash()
	check("dash travels character facing",
		p._dash_dir.distance_to(Vector3(-1, 0, 0)) < 0.01,
		p._dash_dir)
	p._dash_cooldown = 0.0
	p.dash_reverse = true
	p.press_dash()
	check("archer dash reverses character facing",
		p._dash_dir.distance_to(Vector3(1, 0, 0)) < 0.01,
		p._dash_dir)
	p.dash_reverse = false
	p.press_heroic_leap()
	check("heroic leap travels character facing",
		p._leap_velocity.x < 0.0
		and absf(p._leap_velocity.z) < 0.01,
		p._leap_velocity)
	p.queue_free()

	var main: Node3D = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.build_act(0)
	await process_frame
	main._start_run("mage")
	main._transition_stage = -1
	main._transition_left = 0.0
	main._level = 5
	# Facing -x, camera looking +x.
	for class_id in ["mage", "starfall"]:
		main._class_id = class_id
		main._player.global_position = Vector3(0, 5, 0)
		main._player.facing_yaw = PI / 2.0
		main._cam_yaw = -PI / 2.0
		main._class_dash_tech()
		check(class_id + " blink travels character facing",
			main._player.global_position.x < -3.0
			and absf(main._player.global_position.z) < 0.01,
			main._player.global_position)

	# Blink Strike: rival in front of the character
	# (-x) but behind the camera cone. Port lands
	# behind the rival along character facing.
	main._class_id = "shield"
	main._grant_relic(main._relics_by_id()["blink_strike"])
	var rival: Node3D = main._rivals[0]
	for other in main._rivals:
		other.global_position = Vector3(40, 5, 40)
		if other.brain: other.brain.enabled = false
	var entry: Dictionary = main._rival_entry(
		main._rival_name_of(rival))
	entry["disposition"] = "enemy"
	rival.alive = true
	rival.global_position = Vector3(-5, 5, 0)
	main._player.global_position = Vector3(0, 5, 0)
	main._player.facing_yaw = PI / 2.0
	main._cam_yaw = -PI / 2.0
	main._blink_strike_first()
	check("blink strike reads character facing",
		main._player.global_position.distance_to(
			Vector3(-3.5, 5.0, 0)) < 0.01,
		main._player.global_position)

	# Hyperion starfall passive cone: foe in front of
	# the character, behind the camera.
	main._class_id = "starfall"
	main.phase = "day"
	main._abilities.crit_chance = 0.0
	main._player.global_position = Vector3(0, 5, 0)
	main._player.facing_yaw = PI / 2.0
	main._cam_yaw = -PI / 2.0
	rival.global_position = Vector3(-5, 5, 0)
	rival.health_node.armor = 0.0
	rival.health_node.health = 1000.0
	rival.health_node.shield = 0.0
	rival.health_node.overheal = 0.0
	rival.health_node.invulnerable = false
	rival.health_node.dodge_chance = 0.0
	rival.health_node.deflect_projectile_chance = 0.0
	rival.health_node.projectile_immune = false
	main._star_timer = 0.0
	main._tick_new_classes(0.016)
	check("starfall cone reads character facing",
		rival.health_node.health < 1000.0,
		rival.health_node.health)

	# Wisp verify: heal 5% max HP, bubble 10%
	# max HP capped at 10% max HP, no overheal.
	main._max_health = 200.0
	main._player_health.max_health = 200.0
	main._player_health.health = 100.0
	main._player_health.shield = 0.0
	main.set_meta("sprite_next", 0.0)
	main._tick_sprite_mend("sprite")
	check("wisp heal5pct bubble10pct max hp",
		main._player_health.health == 110.0
		and main._player_health.shield == 20.0,
		[main._player_health.health,
			main._player_health.shield])
	main._player_health.health = 199.0
	main._player_health.shield = 0.0
	main._player_health.grant_bubble(15.0, "static_test")
	main.set_meta("sprite_next", 0.0)
	main._tick_sprite_mend("sprite")
	check("wisp no overheal shield cap10pct",
		main._player_health.health == 200.0
		and main._player_health.bubble_pool("wisp")
			== 20.0
		and main._player_health.shield == 35.0,
		[main._player_health.health,
			main._player_health.shield])

	# Wisp sound: mend chime must reach a player.
	main.set_meta("sprite_next", 0.0)
	main._tick_sprite_mend("sprite")
	var wisp_audible := false
	for child in main.get_children():
		if child is AudioStreamPlayer \
				and child.playing \
				and child.stream is AudioStreamWAV \
				and child.stream.mix_rate == 22050:
			wisp_audible = true
	check("wisp mend chime synthesizes", wisp_audible)

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

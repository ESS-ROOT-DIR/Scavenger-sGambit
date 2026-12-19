extends SceneTree
## Laser not lasering (Micheal video): beam cylinder scale was
## set before look_at, which rebuilds the basis and ate the
## length, leaving a 1m stub; targeting used facing cone and
## missed on-screen side foes. Merlin ice laser, Vesta green.
## Run: godot --headless -s tests/test_laser_beam.gd
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
func live_beam(main: Node) -> MeshInstance3D:
	for e in main._beam_pool:
		if float(e.get("left", 0.0)) > 0.0 and e["node"].visible:
			return e["node"]
	return null
func run_class(class_id: String, color_name: String) -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run(class_id)
	finish_transition(main)
	main._started = true
	main._revealed = true
	# Give the class staff so best weapon is not Fists.
	var staff := "wooden_staff" if class_id == "mage" else "acolyte_staff"
	main._abilities.weapons.append(load("res://data/weapons/%s.tres" % staff))
	main._sync_equipped_weapon()
	check(class_id + " staff equipped", str(main._best_weapon().title) != "Fists",
		main._best_weapon().title)
	# Rival 40 degrees off camera forward, 10m: old facing cone
	# (dot 0.7, facing lagging) missed; camera snap must hit.
	main._cam_yaw = 0.0
	main._player.facing_yaw = 0.6
	var rival: Node3D = main._rivals[0]
	for r in main._rivals:
		r.global_position = main._player.global_position + Vector3(40, 0, 40)
	for c in main._creatures:
		c.global_position = main._player.global_position + Vector3(-40, 0, 40)
	var ang := deg_to_rad(40.0)
	rival.global_position = main._player.global_position + Vector3(sin(ang), 0, -cos(ang)) * 10.0
	# Exact beam tick: crit/accuracy/armor/dodge/mode-counter
	# neutralized, auto mult boosted so the tick clears the
	# 1 HP armor floor. Expected folds _player_damage_scale
	# once (effect + class scale + auto inside it); the old
	# auto-only DPS and a double-counted auto both miss it.
	main.set_meta("auto_damage_mult", 10.0)
	main._abilities.crit_chance = 0.0
	main._abilities.accuracy = 10.0
	rival.abilities.toughness = 10.0
	rival.attacker.weapon = null
	rival.health_node.armor = 0.0
	rival.health_node.dodge_chance = 0.0
	rival.health_node.shield = 0.0
	rival.health_node.shield_max = 0.0
	rival.health_node.max_health = 1000.0
	rival.health_node.health = 1000.0
	var hp0: float = rival.health_node.health
	var beam_weapon: Resource = main._best_weapon()
	var expected_tick: float = float(beam_weapon.damage) \
		* main._player_damage_scale(beam_weapon) \
		/ float(beam_weapon.cooldown) * 0.1 \
		* (0.5 if class_id == "mage" else 1.0)
	main._attack_cooldown = 0.0
	main._try_attack()
	check(class_id + " laser damages side foe", rival.health_node.health < hp0,
		[hp0, rival.health_node.health])
	check(class_id + " beam tick folds damage scale once",
		absf((hp0 - rival.health_node.health) - expected_tick) < 0.01,
		[hp0 - rival.health_node.health, expected_tick])
	var beam := live_beam(main)
	check(class_id + " beam visible", beam != null)
	if beam != null:
		check(class_id + " beam full length not 1m stub",
			beam.scale.y > 9.0, beam.scale)
		var mat: StandardMaterial3D = beam.material_override
		if color_name == "ice":
			check("merlin beam ice blue", mat.albedo_color.b > mat.albedo_color.g, mat.albedo_color)
		else:
			check("vesta beam green", mat.albedo_color.g > mat.albedo_color.b, mat.albedo_color)
	# No target: beam still fires down camera forward, no damage.
	for r in main._rivals:
		r.global_position = main._player.global_position + Vector3(40, 0, 40)
	main._aim_snap_target = null
	for e in main._beam_pool: e["left"] = 0.0
	main._attack_cooldown = 0.0
	main._try_attack()
	beam = live_beam(main)
	check(class_id + " beam fires with no target",
		beam != null and beam.scale.y > 17.0,
		beam.scale if beam != null else "none")
	# Attack icon reflects the laser, per class.
	var touch = main._touch
	check(class_id + " touch class wired", touch.skill_class == class_id, touch.skill_class)
	if class_id == "mage":
		check("merlin attack icon is laser art",
			touch._attack_mage_icon != null
			and touch._attack_mage_icon.resource_path.ends_with("attack_mage.png"),
			touch._attack_mage_icon.resource_path if touch._attack_mage_icon else "null")
	else:
		check("vesta attack icon is laser art",
			touch._attack_healer_icon != null
			and touch._attack_healer_icon.resource_path.ends_with("attack_healer.png"),
			touch._attack_healer_icon.resource_path if touch._attack_healer_icon else "null")
	main.queue_free()
	await process_frame
func _init() -> void:
	await run_class("mage", "ice")
	await run_class("healer", "green")
	# Icon files: 512, transparent corners, distinct art.
	for path in ["res://assets/icons/attack_mage.png", "res://assets/icons/attack_healer.png"]:
		var img := Image.load_from_file(path)
		check(path.get_file() + " 512 transparent corner",
			img != null and img.get_width() == 512 and img.get_pixel(0, 0).a == 0.0)
	print("FAILURES ", failures)
	quit(1 if failures > 0 else 0)

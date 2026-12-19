extends SceneTree
## Lilith opener (Micheal): first weapon swing from stealth gets
## full backstab + crouch crit bonus guaranteed, any angle.
## Shadow step usable while stealthed, just a dagger swing after.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1
func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("phantom")
	finish_transition(main)
	main._started = true
	main._run_over = false
	main._revealed = true
	main._transition_stage = -1
	main._level = 1
	main.set_process(false)
	main.set_physics_process(false)
	for rival in main._rivals:
		rival.global_position = main._player.global_position + Vector3(40, 0, 40)
	for creature in main._creatures:
		creature.global_position = main._player.global_position + Vector3(-40, 0, -40)
	var dagger: Resource = load("res://data/weapons/iron_dagger.tres").duplicate()
	dagger.damage_variance = 0.0
	main._abilities.weapons.append(dagger)
	main._equipped = dagger
	main._recompute_stats(false)
	main._abilities.crit_chance = 0.0 # crit must come from opener, not roll
	main._abilities.accuracy = 10.0
	var foe: Node3D = main._rivals[0]
	foe.global_position = main._player.global_position + Vector3(20, 0, 0)
	foe.collision_layer = 4
	if foe.brain: foe.brain.enabled = false
	foe.process_mode = Node.PROCESS_MODE_PAUSABLE
	foe.facing = Vector3(-1, 0, 0) # facing her: no natural backstab
	foe.health_node.max_health = 5000.0
	foe.health_node.health = 5000.0
	foe.health_node.armor = 0.0
	foe.health_node.shield = 0.0
	foe.health_node.dodge_chance = 0.0
	foe.health_node.back_immune = false # opener vs non-Atlas
	foe.health_node.deflect_projectile_chance = 0.0
	foe.abilities.toughness = 10.0
	var foe_attacker: Node = foe.get_node_or_null("Attacker")
	if foe_attacker != null:
		foe_attacker.weapon = null
	main._player.facing_yaw = atan2(-1.2, 0.0)
	var hits: Array = []
	foe.health_node.damaged.connect(func(amount: float, hit: Dictionary) -> void:
		hits.append({"amount": amount, "crit": bool(hit.get("crit", false)), "back": bool(hit.get("back", false))}))
	await physics_frame
	await physics_frame
	await physics_frame
	# Enter stealth (fan fires), reset foe, opener swing frontal.
	main._enter_player_stealth()
	check("stealthed before opener", main._player_stealthed())
	foe.global_position = main._player.global_position + Vector3(1.2, 0, 0)
	foe.health_node.health = 5000.0
	hits.clear()
	var scale: float = 1.0 + float(main._skill_tree.unlocked_skills().size()) * 0.02 + 1.0
	var expected: float = ceilf(9.0 * scale) * (4.0 + 1.5) * 2.5
	main._attack_cooldown = 0.0
	await physics_frame
	await physics_frame
	main._try_attack()
	main._player_attacker._physics_process(0.2)
	check("opener breaks stealth on swing", not main._player_stealthed())
	check("opener full backstab crouch crit exact frontal",
		hits.size() == 1 and is_equal_approx(float(hits[0]["amount"]), expected),
		[hits, expected])
	check("opener crit guaranteed", hits.size() == 1 and bool(hits[0]["crit"]), hits)
	check("opener back flag", hits.size() == 1 and bool(hits[0]["back"]), hits)
	# Second swing: plain, no opener flags.
	main._abilities.crit_chance = 0.0
	foe.health_node.health = 5000.0
	hits.clear()
	main._attack_cooldown = 0.0
	main._player_attacker._wait = 0.0
	main._try_attack()
	main._player_attacker._physics_process(0.2)
	var plain: float = ceilf(9.0 * (scale - 1.0))
	check("second swing plain no bonus",
		hits.size() == 1 and is_equal_approx(float(hits[0]["amount"]), plain)
		and not bool(hits[0]["crit"]) and not bool(hits[0]["back"]),
		[hits, plain])
	# Shadow step while stealthed: stealth stays, lands behind foe.
	main._level = 5
	expected = ceilf(9.0 * (scale + 1.25)) * (4.0 + 1.5) * 2.5
	foe.global_position = main._player.global_position + Vector3(6, 0, 0)
	foe.facing = Vector3(1, 0, 0)
	foe.health_node.health = 5000.0
	main._enter_player_stealth()
	foe.health_node.health = 5000.0
	hits.clear()
	main.set_meta("lilith_blink_cd", 0.0)
	main._on_jump()
	check("shadow step keeps stealth", main._player_stealthed())
	var behind: Vector3 = foe.global_position - main._player.global_position
	check("shadow step lands behind foe facing",
		foe.facing.normalized().dot(behind.normalized()) > 0.9, behind)
	check("shadow step foe stunned", float(foe.get_meta("stun_left", 0.0)) > 0.0)
	# Just a dagger swing: full opener again.
	main._attack_cooldown = 0.0
	main._player_attacker._wait = 0.0
	main._try_attack()
	main._player_attacker._physics_process(0.2)
	check("shadow step dagger swing full opener exact",
		hits.size() == 1 and is_equal_approx(float(hits[0]["amount"]), expected)
		and bool(hits[0]["crit"]) and bool(hits[0]["back"]),
		[hits, expected])
	check("shadow step swing breaks stealth", not main._player_stealthed())
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

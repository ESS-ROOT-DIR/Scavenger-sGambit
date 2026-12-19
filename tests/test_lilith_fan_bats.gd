extends SceneTree
## Lilith exact pins (Micheal): stealth moves 20% slower;
## entering stealth fans black bats for 2x weapon damage
## (scaled by dagger tier) with double lifesteal: 30% of
## fan damage, 60% against bats. Fan does not break stealth.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1
func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0:
			break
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
	# Isolate: every rival/creature far away except targets.
	for rival in main._rivals:
		rival.global_position = main._player.global_position + Vector3(40, 0, 40)
	for creature in main._creatures:
		creature.global_position = main._player.global_position + Vector3(-40, 0, -40)
	# Iron dagger: weapon damage 9, fan must deal exactly 18.
	var dagger: Resource = load("res://data/weapons/iron_dagger.tres").duplicate()
	dagger.damage_variance = 0.0
	main._abilities.weapons.append(dagger)
	main._equipped = dagger
	main._abilities.crit_chance = 0.0
	main._abilities.accuracy = 10.0
	var foe: Node3D = main._rivals[0]
	foe.global_position = main._player.global_position + Vector3(3, 0, 0)
	foe.facing = Vector3(-1, 0, 0) # face the player: no back bonus
	foe.health_node.max_health = 1000.0
	foe.health_node.health = 1000.0
	foe.health_node.armor = 0.0
	foe.health_node.shield = 0.0
	foe.health_node.dodge_chance = 0.0
	if foe.get("abilities") != null:
		foe.abilities.toughness = 10.0
	var foe_attacker: Node = foe.get_node_or_null("Attacker")
	if foe_attacker != null:
		foe_attacker.weapon = null # no mode counter
	var far: Node3D = main._rivals[1]
	far.global_position = main._player.global_position + Vector3(9, 0, 0)
	far.health_node.max_health = 1000.0
	far.health_node.health = 1000.0
	far.health_node.armor = 0.0
	far.health_node.shield = 0.0
	far.health_node.dodge_chance = 0.0
	# Speed positive control: unstealthed phantom 1.15 base.
	main._recompute_stats(false)
	# _recompute_stats (also run inside stealth entry)
	# rewrites crit_chance to phantom 20% at 2.5x, so the
	# crit_chance = 0 above never sticks and the exact
	# fan checks crit-flaked (stone 12 -> 30). The body
	# gets its own abilities copy with crit off; main
	# keeps recomputing speed/stats on its copy.
	var body_abilities: Resource = main._abilities.duplicate()
	body_abilities.crit_chance = 0.0
	main._player.abilities = body_abilities
	var speed_open: float = main._player.speed_mult
	check("unstealthed speed 1.15", is_equal_approx(speed_open, 1.15), speed_open)
	# Enter stealth at half health: fan fires, lifesteal lands.
	main._player_health.max_health = 70.0
	main._max_health = 70.0
	main._player_health.health = 35.0
	main._enter_player_stealth()
	check("stealth active after fan", main._player_stealthed())
	check("fan damage 2x weapon exact", is_equal_approx(foe.health_node.health, 982.0),
		foe.health_node.health)
	check("fan lifesteal double 30 percent exact",
		is_equal_approx(main._player_health.health, 35.0 + 18.0 * 0.30),
		main._player_health.health)
	check("fan radius 8 far foe untouched", is_equal_approx(far.health_node.health, 1000.0),
		far.health_node.health)
	check("stealth speed exactly 20 percent slower",
		is_equal_approx(main._player.speed_mult, speed_open * 0.80),
		[speed_open, main._player.speed_mult])
	check("stealth speed value 0.92", is_equal_approx(main._player.speed_mult, 0.92),
		main._player.speed_mult)
	# Recompute while stealthed keeps the slow (no drift back).
	main._recompute_stats(false)
	check("recompute keeps stealth slow", is_equal_approx(main._player.speed_mult, 0.92),
		main._player.speed_mult)
	# Break restores full speed exactly.
	main._break_player_stealth()
	check("break restores speed 1.15", is_equal_approx(main._player.speed_mult, 1.15),
		main._player.speed_mult)
	# Scaling: stone dagger 6 -> fan 12; mithril 7 -> fan 14.
	main._abilities.weapons.erase(dagger)
	var stone: Resource = load("res://data/weapons/stone_dagger.tres").duplicate()
	stone.damage_variance = 0.0
	main._abilities.weapons.append(stone)
	main._equipped = stone
	foe.health_node.health = 1000.0
	main._player_health.health = 35.0
	main._enter_player_stealth()
	check("fan scales stone dagger 12 exact", is_equal_approx(foe.health_node.health, 988.0),
		foe.health_node.health)
	check("stone fan lifesteal exact",
		is_equal_approx(main._player_health.health, 35.0 + 12.0 * 0.30),
		main._player_health.health)
	main._break_player_stealth()
	main._abilities.weapons.erase(stone)
	var mithril: Resource = load("res://data/weapons/mithril_double_daggers.tres").duplicate()
	mithril.damage_variance = 0.0
	main._abilities.weapons.append(mithril)
	main._equipped = mithril
	foe.health_node.health = 1000.0
	main._player_health.health = 35.0
	main._enter_player_stealth()
	check("fan scales mithril daggers 14 exact", is_equal_approx(foe.health_node.health, 986.0),
		foe.health_node.health)
	main._break_player_stealth()
	# Double lifesteal against a bat: 60% of fan damage.
	var bat: Node3D = null
	for creature in main._creatures:
		if creature.kind == "bat":
			bat = creature
			break
	check("bat exists for lifesteal pin", bat != null)
	if bat != null:
		foe.global_position = main._player.global_position + Vector3(40, 0, 40)
		bat.global_position = main._player.global_position + Vector3(3, 0, 0)
		bat.health_node.max_health = 1000.0
		bat.health_node.health = 1000.0
		bat.health_node.armor = 0.0
		bat.health_node.shield = 0.0
		bat.health_node.dodge_chance = 0.0
		if bat.get("abilities") != null:
			bat.abilities.toughness = 10.0
		var bat_attacker: Node = bat.get_node_or_null("Attacker")
		if bat_attacker != null:
			bat_attacker.weapon = null
		main._player_health.health = 35.0
		main._enter_player_stealth()
		check("fan vs bat damage exact", is_equal_approx(bat.health_node.health, 986.0),
			bat.health_node.health)
		check("fan vs bat lifesteal double 60 percent exact",
			is_equal_approx(main._player_health.health, 35.0 + 14.0 * 0.60),
			main._player_health.health)
		check("fan vs bat keeps stealth", main._player_stealthed())
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

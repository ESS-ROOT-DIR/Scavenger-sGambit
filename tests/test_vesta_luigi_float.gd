extends SceneTree
## Micheal: Vesta invulnerable while Luigi floating, normal
## damage after she lands. Positive controls both sides.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 0
	main._reset_run(false)
	main._start_run("healer")
	finish_transition(main)
	main._collect_xp(35 + 70 + 105 + 140)
	check("vesta level5 class jump", main._level == 5 and main._player.float_mult == 0.12, [main._level, main._player.float_mult])
	for i in 120:
		if main._player.is_on_floor(): break
		await physics_frame
	check("vesta grounded before float", main._player.is_on_floor())
	main._player_health.shield = 0.0
	main._player_health.overheal = 0.0
	main._player_health.armor = 0.0
	main._player_health.dodge_chance = 0.0
	main._player_health.health = main._player_health.max_health
	await process_frame
	var before: float = main._player_health.health
	var grounded_hit: float = main._player_health.take_hit({"damage": 20.0, "kind": "blunt", "mode": "melee", "team": "enemy"})
	check("grounded damage normal positive control", grounded_hit > 0.0 and main._player_health.health < before, [grounded_hit, main._player_health.health])
	main._player_health.health = main._player_health.max_health
	main._on_jump()
	await physics_frame
	await process_frame
	check("luigi float active airborne", main._player.luigi_float_active and not main._player.is_on_floor(), [main._player.luigi_float_active, main._player.is_on_floor()])
	check("luigi float invulnerable flag", main._player_health.invulnerable)
	before = main._player_health.health
	var float_hit: float = main._player_health.take_hit({"damage": 20.0, "kind": "blunt", "mode": "melee", "team": "enemy"})
	check("float damage zero", float_hit == 0.0 and main._player_health.health == before, [float_hit, main._player_health.health, before])
	# Bleed tick must not leak through invulnerability either.
	var se: Node = main._player.get_node_or_null("StatusEffects")
	if se == null:
		se = load("res://addons/status_effects/status_effects.gd").new()
		se.name = "StatusEffects"
		main._player.add_child(se)
	se.apply_stack("bleed", 5.0, 5.0, null, 5, false)
	se._process(1.0)
	check("float bleed tick zero", main._player_health.health == before, main._player_health.health)
	se.stacks.clear()
	for i in 600:
		if not main._player.luigi_float_active: break
		await physics_frame
	check("float ends on land", not main._player.luigi_float_active and main._player.is_on_floor(), [main._player.luigi_float_active, main._player.is_on_floor()])
	await process_frame
	check("landed invulnerable cleared", not main._player_health.invulnerable)
	before = main._player_health.health
	var landed_hit: float = main._player_health.take_hit({"damage": 20.0, "kind": "blunt", "mode": "melee", "team": "enemy"})
	check("landed damage normal", landed_hit > 0.0 and main._player_health.health < before, [landed_hit, main._player_health.health, before])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

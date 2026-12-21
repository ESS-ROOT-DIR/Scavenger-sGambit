extends SceneTree
## Round eighty-five (Micheal 2026-12-21):
## Artemis killed, spawned normal, ported map,
## acts transition, axe. Carryover seams: a rival
## killed by anyone drops her bag, respawn ports
## to her spawn dropping in, and the farming axe
## never rides the act transition into combat.
var failures := 0
func check(n: String, ok: bool,
		d: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + n
		+ ("" if ok else " " + str(d)))
	if not ok: failures += 1
func _init() -> void:
	await process_frame
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 3
	main.run_seed = 4242
	main._reset_run(false)
	main._transition_stage = -1
	main.build_act(1)
	main._started = true
	main._panel.visible = false
	main._panel_id = ""
	main._revealed = false
	main._reveal_act()
	paused = false
	var archer: Node = null
	var other: Node = null
	for r in main._rivals:
		if r.class_id == "archer":
			archer = r
		elif other == null:
			other = r
	# Killed by a rival, not the player: bag drops
	# anyway, player loots nothing, respawn arms.
	archer.bag.add(main._items["mithril"], 7)
	var player_mithril: int = main._bag.count("mithril")
	archer.health_node.last_attacker = other
	archer.health_node.health = 0.0
	main._on_rival_died(archer)
	check("rival kill drops artemis bag",
		archer.bag.count("mithril") == 0
		and main._bag.count("mithril")
			== player_mithril,
		[archer.bag.count("mithril"),
			main._bag.count("mithril")])
	check("respawn timer armed normal",
		float(archer.get_meta("respawn_left", 0.0))
			> 11.0
		and not archer.alive,
		archer.get_meta("respawn_left", 0.0))
	# Ported map: respawn lands at her spawn point,
	# dropping in with brain off until she lands.
	var spawn_at: Vector2 = main._spawns[
		main._rivals.find(archer) + 1]
	archer.respawn(main._terrain.ground_position(
		spawn_at.x, spawn_at.y, 0.1))
	check("respawn ports to spawn dropping",
		Vector2(archer.global_position.x,
			archer.global_position.z)
			.distance_to(spawn_at) < 0.01
		and bool(archer.get_meta(
			"respawn_settling", false))
		and not archer.brain.enabled
		and archer.alive,
		archer.global_position)
	# Axe out farming, act transition: tool goes
	# away, combat weapon back in hand.
	var axe: Resource = load(
		"res://data/weapons/axe.tres")
	main._abilities.weapons.append(axe)
	main._farming = true
	main._player_attacker.weapon = axe
	main._begin_act_transition(2)
	check("axe never rides act transition",
		not main._farming
		and str(main._player_attacker.weapon.title)
			!= "Axe",
		[main._farming,
			main._player_attacker.weapon.title])
	# Control: axe itself still owned after the
	# transition, tools carry between acts.
	var owns_axe := false
	for w in main._abilities.weapons:
		if str(w.title) == "Axe":
			owns_axe = true
	check("axe owned across acts control", owns_axe)
	main.free()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

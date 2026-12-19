extends SceneTree
## Portal auto-grant, unique forever pool, restore, consumers.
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
	main._reset_run(false)
	main._meta.drafted_relics = []
	main._meta.kept_relic = {}
	main._meta.kept_relics_by_class = {"shield": {"id": "blood_pact", "level": 1}}
	main._start_run("shield")
	finish_transition(main)
	check("kept prestige relic restored active", main._skill_tree.is_unlocked("blood_pact") and main._effect("blood_pact") == 1.0)
	main._grant_relic(main._relics_by_id()["feather_step"])
	check("bag lines describe relics", main._owned_relic_lines().size() == 2 and "Blood Pact" in main._owned_relic_lines()[0], main._owned_relic_lines())
	main._player_health.health = 50.0
	main._on_body_damaged(20.0, {"from": main._player}, main._rivals[0])
	check("blood pact lifesteal consumer", main._player_health.health == 52.0, main._player_health.health)
	main._player._dash_cooldown = 9.0
	var creature: Node3D = main._creatures[0]
	creature.health_node.last_attacker = main._player
	main._on_creature_died(creature)
	check("feather kill refreshes dash", main._player._dash_cooldown == 0.0, main._player._dash_cooldown)
	for expected_act in 4:
		main.act = expected_act
		main._act_cleared = false
		main._portal_open = true
		main._player.global_position = Vector3(0, main._player.global_position.y, 0)
		var before: int = main._owned_relic_ids().size()
		main._tick_run_loop(0.016)
		check("portal act %d double options" % (expected_act + 1), main._panel_id == "relic" and main._relic_options.size() == 2, main._panel_id)
		main._relic_reveal.tick(10.0)
		var new_id: String = main._relic_options[0].id
		var chosen: Resource = main._relic_options[0]
		main._choose_relic_option(0)
		if main._panel_id == "relic_affix":
			main._pick_relic_affix(chosen, "of_the_bulwark")
		if main._panel_id == "relic_swap":
			main._swap_relic(str(main._run_relics[1]), new_id)
		check("portal act %d ok grants one" % (expected_act + 1), main._owned_relic_ids().size() == mini(before + 1, 5) and new_id in main._owned_relic_ids(), main._owned_relic_ids())
		if expected_act == 3:
			if main._panel_id == "gambit_relic":
				main._show_nemesis_offer()
			if main._panel_id == "nemesis_choice":
				main._extract_run()
			main._retain_choice("blood_pact")
			if main._panel_id == "relic_upgrade": main._end_run(true)
		if expected_act < 3:
			check("loading artwork timer act %d" % (expected_act + 2), main._loading_overlay.visible and main._loading_timer_label.text == "5")
			finish_transition(main)
			check("advanced act %d" % (expected_act + 2), main.act == expected_act + 1, main.act)
	var owned: Array = main._owned_relic_ids()
	var unique := {}
	for id in owned: unique[id] = true
	check("kept plus feather plus four acts capped five unique", owned.size() == 5 and unique.size() == 5, owned)
	check("final portal ends run after grant", main._run_over)
	main._reset_run(false)
	main._meta.kept_relics_by_class.erase("archer")
	main._meta.class_relics.erase("archer")
	main._start_run("archer")
	finish_transition(main)
	check("Atlas relics do not carry to Artemis", main._owned_relic_ids().is_empty() and main._owned_relic_lines().is_empty() and main._owned_relic_ids("shield") == ["blood_pact"], [main._owned_relic_ids(), main._owned_relic_ids("shield")])
	for relic in main._relics: main._grant_relic(relic)
	check("Artemis five total cap", main._owned_relic_ids().size() == 5 and main._owned_relic_ids("shield") == ["blood_pact"], [main._owned_relic_ids(), main._owned_relic_ids("shield")])
	var saved: Array = main._meta.drafted_relics.duplicate()
	main._meta.season_week = "old-week"
	main._meta._apply_weekly_season()
	check("weekly reset does not wipe relics", main._meta.drafted_relics == saved, main._meta.drafted_relics)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

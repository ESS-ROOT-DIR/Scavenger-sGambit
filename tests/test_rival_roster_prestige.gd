extends SceneTree
## Micheal 2026-12-18: rival roster by difficulty. Normal
## Atlas/Artemis/Zephyr only, Hard adds Vulcan/Merlin, Hell
## adds Vesta/Lilith, Nightmare adds Wukong/Hyperion. Beat
## Act Four on Nightmare is the first prestige gate.
## Scoreboard: normalized rival names, player class name,
## character icons, zero entities omitted.
## Run: godot --headless -s tests/test_rival_roster_prestige.gd

const Roster := preload("res://game/rival_roster.gd")
const Prestige := preload("res://game/prestige.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func panel_text(main: Node) -> String:
	var bits: Array[String] = []
	var stack: Array = [main._panel_box]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is Label or node is Button:
			bits.append(node.text)
		stack.append_array(node.get_children())
	return "\n".join(bits)

func panel_icons(main: Node) -> int:
	var n := 0
	var stack: Array = [main._panel_box]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is TextureRect and node.texture != null:
			n += 1
		stack.append_array(node.get_children())
	return n

func _init() -> void:
	# Roster truth, exact titles per tier.
	check("normal roster atlas artemis zephyr",
		Roster.titles_for(0) == ["Atlas", "Artemis", "Zephyr"],
		Roster.titles_for(0))
	check("hard adds vulcan merlin",
		Roster.titles_for(1) == ["Atlas", "Artemis", "Zephyr",
			"Vulcan", "Merlin"], Roster.titles_for(1))
	check("hell adds vesta lilith",
		Roster.titles_for(2) == ["Atlas", "Artemis", "Zephyr",
			"Vulcan", "Merlin", "Vesta", "Lilith"],
		Roster.titles_for(2))
	check("nightmare adds wukong hyperion, all nine",
		Roster.titles_for(3).size() == 9
		and Roster.added_at(3) == ["Wukong", "Hyperion"],
		Roster.titles_for(3))
	check("counts 3 5 7 9",
		[Roster.count_for(0), Roster.count_for(1),
			Roster.count_for(2), Roster.count_for(3)] == [3, 5, 7, 9])
	check("no grunt in match roster",
		"grunt" not in Roster.archetypes_for(3))
	check("difficulty clamped",
		Roster.count_for(-1) == 3 and Roster.count_for(99) == 9)

	# Prestige first gate (round eighty-two): the
	# Nightmare nemesis kill, not Act Four alone.
	var fresh := {"victories": 0, "victories_by_difficulty": [0, 0, 0, 0],
		"classes_won": []}
	check("fresh no prestige, gate text names nightmare",
		Prestige.tier_of(fresh) == 0
		and "Nightmare" in Prestige.first_gate_text(fresh))
	var normal_farmer := {"victories": 20,
		"victories_by_difficulty": [20, 0, 0, 0],
		"classes_won": ["shield"]}
	check("farmed normal never prestiges",
		Prestige.tier_of(normal_farmer) == 0
		and not Prestige.first_gate_met(normal_farmer))
	var hell_win := {"victories": 3,
		"victories_by_difficulty": [1, 1, 1, 0],
		"classes_won": ["shield"]}
	check("hell win still no prestige",
		Prestige.tier_of(hell_win) == 0)
	var nightmare_win := {"victories": 4,
		"victories_by_difficulty": [1, 1, 1, 1],
		"classes_won": ["shield"],
		"nightmare_nemesis_wins": 1}
	check("nightmare nemesis opens prestige 1",
		Prestige.first_gate_met(nightmare_win)
		and Prestige.tier_of(nightmare_win) == 1,
		Prestige.tier_of(nightmare_win))
	var legend := {"victories": 15,
		"victories_by_difficulty": [4, 4, 4, 3],
		"classes_won": ["shield", "archer", "climber", "mage",
			"bomber", "monk"],
		"nightmare_nemesis_wins": 3}
	check("full record still legend", Prestige.tier_of(legend) == 5)
	check("next needs name nightmare gate",
		"beat Act Four on Nightmare" in Prestige.next_tier_needs(fresh),
		Prestige.next_tier_needs(fresh))

	# Live bodies per difficulty, rebuilt on tier change.
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._start_run("shield")
	main._transition_stage = -1
	for difficulty in 4:
		main._meta.difficulty = difficulty
		main.build_act(0)
		await physics_frame
		main._transition_stage = -1
		var archs: Array = []
		for rival in main._rivals:
			archs.append(str(rival.get_meta("archetype", "")))
		check("live roster difficulty %d" % difficulty,
			archs == Roster.archetypes_for(difficulty), archs)
		check("spawns sized difficulty %d" % difficulty,
			main._spawns.size() == Roster.count_for(difficulty) + 1,
			main._spawns.size())
	# Nightmare bodies: names, starting weapons, craft lines.
	var by_arch := {}
	for rival in main._rivals:
		by_arch[str(rival.get_meta("archetype"))] = rival
	check("normalized rival names",
		by_arch["shield"].rival_name == "Iris"
		and by_arch["phantom"].rival_name == "Nyx"
		and by_arch["monk"].rival_name == "Jin"
		and by_arch["starfall"].rival_name == "Sol",
		[by_arch["shield"].rival_name, by_arch["phantom"].rival_name])
	check("artemis dagger, hyperion iron chakram inherent",
		str(by_arch["archer"].best_weapon().title) == "Stone Dagger"
		and str(by_arch["starfall"].best_weapon().title) == "Iron Chakram",
		[by_arch["archer"].best_weapon().title,
			by_arch["starfall"].best_weapon().title])
	check("new class craft lines wired",
		by_arch["phantom"].brain.craft_priority[0] == "stone_dagger"
		and by_arch["monk"].brain.craft_priority[0] == "leather_gloves"
		and by_arch["starfall"].brain.craft_priority[0] == "mithril_chakram")
	check("portal drives scale to nine",
		main._portal_drive(0)["label"] in ["eager", "normal", "reluctant"]
		and main._portal_drive(8)["label"] in ["eager", "normal", "reluctant"])

	# Scoreboard identity, icons, zero omission.
	main._started = true
	main._revealed = true
	main.act = 0
	main._scoreboard.clear()
	var iris: Node3D = by_arch["shield"]
	iris.rival_name = "Apex Champion"  # rename must not leak in
	main._score_damage(12.0, {"from": iris}, main._player)
	main._score_damage(30.0, {"from": main._player}, iris)
	# A zero rival row and a zero act row: both must vanish.
	main._scoreboard["Act 1"]["rivals"]["phantom"] = {
		"dealt": 0.0, "taken": 0.0, "kills": 0,
		"archetype": "phantom", "name": "Nyx", "title": "Lilith"}
	main._scoreboard["Act 2"] = {"rival_damage": 0.0,
		"player_damage": 0.0, "healing": 0.0, "rival_kills": 0,
		"rivals": {}}
	main._run_over = false
	main._player_dying = true
	main._end_run(false)
	await process_frame
	var text := panel_text(main)
	check("scoreboard player class named",
		"SCOREBOARD · You, Atlas" in text, text.left(300))
	check("scoreboard person only, no class name",
		"Iris" in text and "Iris · Atlas" not in text
		and "Apex Champion" not in text,
		text.left(600))
	check("scoreboard zero entities omitted",
		"Nyx" not in text and "Act 2" not in text
		and "no rival contact" not in text, text.left(600))
	check("scoreboard character icons present",
		panel_icons(main) >= 3, panel_icons(main))
	print("FAILURES ", failures)
	quit(1 if failures else 0)

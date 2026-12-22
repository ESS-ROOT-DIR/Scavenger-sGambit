extends SceneTree
## Round one hundred thirty-three (Micheal
## 2026-12-22 17:59 EST, screenshot): beat Normal
## one shot on the new account, Nemesis Reward
## panel offered raw ids (kept_relic_upgrade /
## main_ability_upgrade / epic_cartridge) with no
## clue what each pays, and the Bat down toast sat
## on top of the panel title. Labels must say what
## each choice pays in plain words, and the toast
## must never sit on the open panel.
var failures := 0
var passes := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)
func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
func _init() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(2400, 1080)
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 0
	main._meta.victories = 1
	main._meta.victories_by_difficulty = {"3": 1}
	main._meta.classes_won = ["shield"]
	main._meta.nightmare_nemesis_wins = 1
	main._meta.rival_state = {
		"Iris": {"disposition": "friendly",
			"friendship": 800},
		"Mara": {"disposition": "nemesis",
			"friendship": 0},
		"Vex": {"disposition": "enemy",
			"friendship": 0},
		"Orin": {"disposition": "enemy",
			"friendship": 0}}
	var live_week: String = main._meta.week_key_now()
	main._meta.season_week = live_week
	main._meta.nemesis_reward_week = ""
	main._meta.kept_relics_by_class = {
		"shield": {"id": "glass_cannon", "level": 2}}
	main._meta.relic_upgrade_week = ""
	main._meta.owned_cartridges = []
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	main.act = 3
	main._open_panel("Nemesis", "nemesis_choice")
	main._face_nemesis()
	var nemesis: Node3D = main._rivals[1]
	nemesis.health_node.last_attacker = main._player
	main._on_rival_died(nemesis)
	await process_frame
	check("nemesis reward panel opens",
		main._panel.visible
		and main._panel_id == "nemesis_premium",
		main._panel_id)
	var texts: Array[String] = []
	for child in main._panel_box.get_children():
		if child is Button:
			texts.append(child.text)
	check("three reward choices offered",
		texts.size() == 3, texts)
	var joined := " | ".join(texts)
	check("no raw reward ids on buttons",
		not "kept_relic_upgrade" in joined
		and not "main_ability_upgrade" in joined
		and not "epic_cartridge" in joined
		and not "_" in joined,
		joined)
	check("relic choice says what it pays",
		"relic" in joined.to_lower()
		and "+1" in joined,
		joined)
	check("ability choice says what it pays",
		"ability" in joined.to_lower()
		and "0.5" in joined,
		joined)
	check("cartridge choice names the cartridge",
		"Bubble Trappers" in joined,
		joined)
	# Toast overlap: the Bat down toast from his
	# screenshot must clear the open panel, title
	# included, not sit on it.
	main._started = true
	main._revealed = true
	main._run_over = false
	main._show_toast(
		"Bat down. +Bat Wing x1 +meat +1 shards")
	for i in 4:
		await process_frame
	var toast_rect: Rect2 = \
		main._toast_label.get_global_rect()
	var panel_rect: Rect2 = \
		main._panel.get_global_rect()
	check("toast visible beside open panel",
		main._toast_label.visible
		and main._toast_label.text.begins_with(
			"Bat down"),
		[main._toast_label.visible,
			main._toast_label.text])
	check("toast does not overlap panel",
		not toast_rect.intersects(panel_rect),
		[toast_rect, panel_rect])
	# Claiming names the reward in plain words too,
	# never the raw id.
	main._apply_nemesis_premium(
		"main_ability_upgrade")
	check("claim toast plain words",
		not ("_" in main._toast)
		and "ability" in main._toast.to_lower(),
		main._toast)
	print("passes: ", passes,
		" failures: ", failures)
	quit(1 if failures > 0 else 0)

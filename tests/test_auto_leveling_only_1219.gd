extends SceneTree
## Micheal 2026-12-19: "why do we have level choices again
## instead of auto leveling like we have had forever now."
## Level choices removed: auto boosts apply on level-up, no
## skill points, no spend panel, no signalling light, and
## the toast names the boost only, never a choice.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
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
	main._meta.difficulty = 0
	main._meta.kept_relics_by_class = {}
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	check("start level 1 no points banked",
		main._level == 1 and main._skill_tree.points == 0,
		[main._level, main._skill_tree.points])
	var tree_loaded := 0
	for skill in main._skill_tree.all_skills():
		if str(skill.get("pool")) == "tree":
			tree_loaded += 1
	check("tree skills parked relics still loaded",
		tree_loaded == 0
		and main._skill_tree.all_skills().size() > 0, tree_loaded)
	# Level up: auto boost applies by itself, nothing to spend.
	main._xp = 0
	main._recompute_stats(true)
	main._player_health.health = 1.0
	main._collect_xp(35)
	check("level 2 auto hardened applies",
		main._level == 2
		and main._effect("armor") == 1.0
		and main._max_health == 180.0,
		[main._level, main._effect("armor"), main._max_health])
	check("level up earns no skill point",
		main._skill_tree.points == 0, main._skill_tree.points)
	check("level up full hp on grown bar",
		main._player_health.health == main._max_health,
		[main._player_health.health, main._max_health])
	check("toast names boost never a choice",
		"Level 2:" in main._toast and "Full HP." in main._toast
		and "choose" not in main._toast
		and "skill point" not in main._toast, main._toast)
	# Multi-level jump: still auto only, last toast wins.
	main._collect_xp(70 + 105)
	check("multi level auto only no points",
		main._level == 4 and main._skill_tree.points == 0
		and "Level 4:" in main._toast
		and "choose" not in main._toast,
		[main._level, main._skill_tree.points, main._toast])
	# Skills light never signals: force it lit, HUD tick darks it.
	main._touch.cooldowns["skill"] = 1.0
	main._update_phase(false, 0.0)
	check("skills light stays dark after level up",
		float(main._touch.cooldowns["skill"]) == 0.0,
		main._touch.cooldowns["skill"])
	check("no skill choice api in main",
		not main.has_method("_unlock_skill")
		and not main.has_method("_skill_ready")
		and not main.has_method("_skill_gate"))
	# Panel is a readout of applied boosts, no spend buttons.
	main._toggle_skill_panel()
	var spend_buttons := 0
	var readout_lines := 0
	var head_text := ""
	for child in main._panel_box.get_children():
		if child is Button and " pt -" in child.text:
			spend_buttons += 1
		if child is Button and child.text.begins_with("Lv"):
			readout_lines += 1
	if main._panel_box.get_child_count() > 0:
		var head = main._panel_box.get_child(0)
		if head is Label:
			head_text = head.text
	check("skills panel readout only",
		spend_buttons == 0 and readout_lines == 3,
		[spend_buttons, readout_lines])
	check("skills panel title no points",
		head_text == "Skills  Lv4", head_text)
	main._toggle_skill_panel()
	# Difficulty start levels grant no points either: the
	# skipped levels are auto boosts, already applied.
	main._meta.difficulty = 3
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	check("nightmare start level 5 no points",
		main._level == 5 and main._skill_tree.points == 0,
		[main._level, main._skill_tree.points])
	check("start boosts already applied",
		main._effect("damage") > 0.0
		and main._max_health > 140.0,
		[main._effect("damage"), main._max_health])
	print("failures: ", failures)
	quit(1 if failures else 0)

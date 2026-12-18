extends SceneTree
## P0 leveling hollow fix: auto-boosts apply (not panel text),
## skill points spend through the panel buttons, denied skills
## refuse, all 19 tree skills load, rival auto parity.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
func _init() -> void:
	var AutoLevels := preload("res://game/auto_levels.gd")
	# Pure module: no hollow lines, totals sum, level 1 empty.
	var hollow := 0
	for cls in AutoLevels.CLASSES:
		for lv in range(2, 11):
			if AutoLevels.boost(cls, lv) == "" \
					or AutoLevels.effects_at(cls, lv).is_empty():
				hollow += 1
	check("every auto boost has applied effects", hollow == 0, hollow)
	check("level1 totals empty",
		AutoLevels.totals("shield", 1).is_empty())
	var atlas10: Dictionary = AutoLevels.totals("shield", 10)
	check("atlas10 totals damage hp speed armor slam bulwark",
		is_equal_approx(float(atlas10["damage"]), 0.50)
		and float(atlas10["max_health"]) == 100.0
		and is_equal_approx(float(atlas10["move_speed"]), 0.10)
		and float(atlas10["armor"]) == 2.0
		and float(atlas10["slam_stun"]) == 1.0
		and float(atlas10["bulwark_friend_bubble"]) == 30.0, atlas10)
	check("named L5 L10 ride real systems",
		AutoLevels.effect("mage", 10, "auto_nova") == 1.0
		and AutoLevels.effect("starfall", 5, "auto_volley") == 1.0
		and AutoLevels.effect("starfall", 10, "auto_bigshot") == 1.0
		and AutoLevels.effect("climber", 10, "fan_of_knives") == 1.0
		and AutoLevels.effect("healer", 10, "revive_grace") == 1.0)

	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 0
	main._meta.kept_relics_by_class = {}
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	# All tree skills load, roundhouse included.
	var tree_ids: Array = []
	for skill in main._skill_tree.all_skills():
		if str(skill.get("pool")) == "tree":
			tree_ids.append(str(skill.id))
	check("all 20 tree skills loaded", tree_ids.size() == 20
		and "roundhouse" in tree_ids and "ballistics" in tree_ids
		and "deadly_eye2" in tree_ids, tree_ids)
	# Level up applies: Atlas L2 +25% damage, L3 +40 HP on the bar.
	main._level = 1
	main._xp = 0
	main._recompute_stats(true)
	var hp1: float = main._max_health
	main._collect_xp(65)
	check("level2 damage applies", main._level == 2
		and is_equal_approx(main._effect("damage"), 0.25),
		[main._level, main._effect("damage")])
	main._collect_xp(130)
	check("level3 hp applies full heal grown bar",
		main._level == 3 and main._max_health == hp1 + 40.0
		and main._player_health.health == main._max_health,
		[main._level, hp1, main._max_health])
	check("skill points earned", main._skill_tree.points == 2,
		main._skill_tree.points)
	# Spend through the panel: a real enabled button exists and
	# pressing it spends the point and applies the effect.
	main._toggle_skill_panel()
	var buttons: Array = []
	for child in main._panel_box.get_children():
		if child is Button and child.text.begins_with("Vitality  Lv"):
			buttons.append(child)
	check("panel has spendable vitality button",
		buttons.size() == 1 and not buttons[0].disabled,
		buttons.size())
	var hp_before: float = main._max_health
	if buttons.size() == 1:
		buttons[0].pressed.emit()
	check("spend applies vitality point gone hp up",
		main._skill_tree.is_unlocked("vitality")
		and main._skill_tree.points == 1
		and main._max_health > hp_before,
		[main._skill_tree.points, hp_before, main._max_health])
	# Denied for class refuses even with points and gate met:
	# Atlas never nimble/swift/crit, panel never renders them.
	main._skill_tree.add_points(9)
	main._level = 10
	var by_id := {}
	for skill in main._skill_tree.all_skills():
		by_id[str(skill.id)] = skill
	var pts: int = main._skill_tree.points
	main._unlock_skill(by_id["nimble"])
	main._unlock_skill(by_id["swift"])
	main._unlock_skill(by_id["deadly_eye"])
	check("denied skills refuse spend",
		not main._skill_tree.is_unlocked("nimble")
		and not main._skill_tree.is_unlocked("swift")
		and main._skill_tree.points == pts, main._skill_tree.points)
	main._panel.visible = false
	main._panel_id = ""
	main._toggle_skill_panel()
	var denied_rendered := false
	for child in main._panel_box.get_children():
		if child is Button and ("Nimble" in child.text
				or "Swift" in child.text):
			denied_rendered = true
	check("denied skills not rendered", not denied_rendered)
	# Atlas L10 auto totals live in _effect.
	check("atlas10 live effect fold",
		is_equal_approx(main._effect("damage"), 0.50)
		and main._effect("slam_stun") == 1.0
		and main._effect("bulwark_friend_bubble") == 30.0,
		main._effect("damage"))
	# Rival parity: level 5 rival carries auto HP/damage/speed.
	var rival: Node3D = main._rivals[0]
	var arch: String = main._rival_archetype(0)
	rival.set_meta("level", 5)
	main._apply_rival_relics(0, 100.0)
	var auto5: Dictionary = AutoLevels.totals(arch, 5)
	check("rival auto parity hp damage speed",
		rival.health_node.max_health >= 100.0
			+ float(auto5.get("max_health", 0.0)) + 40.0
		and rival.attacker.damage_scale >= 1.0
			+ float(auto5.get("damage", 0.0))
		and is_equal_approx(float(rival.get_meta("auto_move_speed")),
			float(auto5.get("move_speed", 0.0))),
		[arch, rival.health_node.max_health,
			rival.attacker.damage_scale])
	print("failures: ", failures)
	quit(1 if failures else 0)

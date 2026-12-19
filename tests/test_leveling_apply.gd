extends SceneTree
## Auto-leveling only (Micheal 2026-12-19): auto-boosts
## apply, no skill points or choices, tree skills parked,
## panel is a readout, rival auto parity.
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
	# Strength only: Atlas gets NO speed line, ever.
	check("atlas10 totals damage hp armor slam regen bulwark no speed",
		is_equal_approx(float(atlas10["damage"]), 0.50)
		and float(atlas10["max_health"]) == 100.0
		and not atlas10.has("move_speed")
		and float(atlas10["armor"]) == 3.0
		and float(atlas10["slam_stun"]) == 1.0
		and float(atlas10["hp_regen"]) == 5.0
		and float(atlas10["shield"]) == 50.0, atlas10)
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
	# Tree skills parked, not loaded; relics ride the holder.
	var tree_ids: Array = []
	for skill in main._skill_tree.all_skills():
		if str(skill.get("pool")) == "tree":
			tree_ids.append(str(skill.id))
	check("tree skills parked relics loaded", tree_ids.is_empty()
		and main._skill_tree.all_skills().size() > 0, tree_ids)
	# Level up applies: Atlas L2 Hardened +40 HP/+1 armor,
	# L3 Shield Bash slam stun.
	main._level = 1
	main._xp = 0
	main._recompute_stats(true)
	var hp1: float = main._max_health
	main._collect_xp(65)
	check("level2 hardened hp armor applies full heal grown bar",
		main._level == 2 and main._max_health == hp1 + 40.0
		and main._effect("armor") == 1.0
		and main._player_health.health == main._max_health,
		[main._level, hp1, main._max_health])
	main._collect_xp(130)
	check("level3 shield bash slam applies",
		main._level == 3 and main._effect("slam_stun") == 1.0
		and main._max_health == hp1 + 40.0,
		[main._level, hp1, main._max_health])
	check("no skill points earned auto only",
		main._skill_tree.points == 0, main._skill_tree.points)
	# Panel is a named-passive readout: click rows show
	# detail, no spend buttons at all.
	main._toggle_skill_panel()
	var buttons: Array = []
	var readout: Array = []
	var detail_label: Label = null
	for child in main._panel_box.get_children():
		if child is Button and " pt -" in child.text:
			buttons.append(child)
		if child is Button and child.text.begins_with("Lv"):
			readout.append(child)
		if child is Label and child.name == "PassiveDetail":
			detail_label = child
	check("panel readout no spend buttons",
		buttons.is_empty() and readout.size() == 2
		and detail_label != null,
		[buttons.size(), readout.size()])
	if readout.size() == 2 and detail_label != null:
		readout[0].pressed.emit()
	check("panel click shows passive detail guts",
		detail_label != null
		and "Hardened" in detail_label.text
		and "+40 max HP" in detail_label.text
		and "never faster" in detail_label.text,
		detail_label.text if detail_label else "none")
	var hp_before: float = main._max_health
	check("readout changes nothing auto already applied",
		not main._skill_tree.is_unlocked("vitality")
		and main._skill_tree.points == 0
		and main._max_health == hp_before,
		[main._skill_tree.points, hp_before, main._max_health])
	# No choice API at any level, nothing unlocks by hand.
	main._level = 10
	check("no skill choice api at level 10",
		not main.has_method("_unlock_skill")
		and not main.has_method("_skill_ready")
		and not main._skill_tree.is_unlocked("nimble")
		and main._skill_tree.points == 0, main._skill_tree.points)
	main._panel.visible = false
	main._panel_id = ""
	main._toggle_skill_panel()
	var denied_rendered := false
	for child in main._panel_box.get_children():
		if child is Button and ("Nimble" in child.text
				or "Swift" in child.text):
			denied_rendered = true
	check("no choice skills rendered", not denied_rendered)
	# Atlas L10 auto totals live in _effect.
	check("atlas10 live effect fold",
		is_equal_approx(main._effect("damage"), 0.50)
		and main._effect("slam_stun") == 1.0
		and main._effect("shield") == 50.0,
		main._effect("damage"))
	# Rival parity: level 5 rival carries auto HP/damage/speed.
	var rival: Node3D = main._rivals[0]
	var arch: String = main._rival_archetype(0)
	rival.set_meta("level", 5)
	main._apply_rival_relics(0, 100.0)
	var auto5: Dictionary = AutoLevels.totals(arch, 5)
	# Base HP rides the difficulty multiplier (Normal
	# graded easier 2026-12-19); auto HP stacks on top.
	var Meta := load("res://game/meta.gd")
	check("rival auto parity hp damage speed",
		rival.health_node.max_health >= 100.0
			* Meta.enemy_hp_mult(0)
			+ float(auto5.get("max_health", 0.0))
		and rival.attacker.damage_scale
			>= Meta.enemy_damage_mult(0)
			+ float(auto5.get("damage", 0.0))
		and is_equal_approx(float(rival.get_meta("auto_move_speed")),
			float(auto5.get("move_speed", 0.0))),
		[arch, rival.health_node.max_health,
			rival.attacker.damage_scale])
	print("failures: ", failures)
	quit(1 if failures else 0)

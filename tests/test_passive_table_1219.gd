extends SceneTree
## Passive table (Micheal 2026-12-19, overnight round
## four): every passive named with click detail guts,
## strength only never weakness mitigation, L7 buffs
## dash AND jump cooldowns, L9 HP regen HoT tier,
## Vulcan/Wukong/Hyperion signatures, rival parity
## same table same rates.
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
	# Named + detail + effects, every class, every level.
	var hollow := 0
	for cls in AutoLevels.CLASSES:
		for lv in range(2, 11):
			var detail: String = AutoLevels.detail(cls, lv)
			var has_digit := false
			for ch in detail:
				if ch.is_valid_int(): has_digit = true
			if AutoLevels.passive_name(cls, lv) == "" \
					or detail.length() < 30 or not has_digit \
					or AutoLevels.effects_at(cls, lv).is_empty() \
					or not AutoLevels.boost(cls, lv).begins_with(
						AutoLevels.passive_name(cls, lv)):
				hollow += 1
	check("every passive named detail guts effects", hollow == 0,
		hollow)
	# Strength law: no speed for Atlas/Merlin, no tank HP
	# for the squishy six. Positive control: Atlas and
	# Vulcan and Wukong DO carry HP, they are the tanks.
	var weakness := 0
	for lv in range(2, 11):
		for cls in ["shield", "mage"]:
			if AutoLevels.effects_at(cls, lv).has("move_speed"):
				weakness += 1
		for cls in ["archer", "climber", "mage", "healer",
				"phantom", "starfall"]:
			if AutoLevels.effects_at(cls, lv).has("max_health"):
				weakness += 1
	check("strength only no weakness mitigation", weakness == 0,
		weakness)
	check("tanks keep hp positive control",
		AutoLevels.effect("shield", 10, "max_health") == 100.0
		and AutoLevels.effect("bomber", 10, "max_health") == 80.0
		and AutoLevels.effect("monk", 10, "max_health") == 40.0)
	# L7 both cooldowns, L9 regen, every class.
	var l7_ok := true
	var l9_ok := true
	for cls in AutoLevels.CLASSES:
		l7_ok = l7_ok and is_equal_approx(
			AutoLevels.effect(cls, 7, "passive_dash_cd"), -0.20) \
			and is_equal_approx(
			AutoLevels.effect(cls, 7, "passive_jump_cd"), -0.20) \
			and AutoLevels.effect(cls, 6, "passive_dash_cd") == 0.0
		l9_ok = l9_ok and AutoLevels.effect(cls, 9, "hp_regen") > 0.0 \
			and AutoLevels.effect(cls, 8, "hp_regen") == 0.0
	check("l7 dash and jump cooldowns both -20 all classes", l7_ok)
	check("l9 hp regen hot tier all classes", l9_ok)
	# Vulcan / Wukong / Hyperion signatures.
	check("vulcan signature totals",
		AutoLevels.effect("bomber", 10, "death_boom") == 1.0
		and is_equal_approx(
			AutoLevels.effect("bomber", 10, "fire_trail"), 0.75)
		and AutoLevels.effect("bomber", 10, "armor") == 1.0
		and AutoLevels.effect("bomber", 5, "big_bomb_radius") == 0.5
		and AutoLevels.passive_name("bomber", 10) == "Auto-Cracker"
		and "3s death fuse" in AutoLevels.detail("bomber", 10))
	check("wukong signature totals",
		is_equal_approx(AutoLevels.effect("monk", 10, "crit_chance"), 0.15)
		and AutoLevels.effect("monk", 9, "stomp_shockwave") == 1.0
		and AutoLevels.effect("monk", 10, "fists_of_fury") == 1.0
		and AutoLevels.effect("monk", 10, "hp_regen") == 4.0
		and "1.5x damage" in AutoLevels.detail("monk", 2))
	check("hyperion signature totals",
		AutoLevels.effect("starfall", 7, "blink_distance") == 0.5
		and is_equal_approx(
			AutoLevels.effect("starfall", 10, "crit_chance"), 0.30)
		and AutoLevels.effect("starfall", 9, "crit_mult") == 0.25
		and AutoLevels.effect("starfall", 10, "auto_bigshot") == 1.0
		and "Flash of Light" == AutoLevels.passive_name("starfall", 5))

	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 0
	main._meta.kept_relics_by_class = {}
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	# L7 live: Atlas dash mult and jump cd both drop 20%
	# (Atlas is on the gear dash_cooldown exclusion list,
	# the passive cut must still land).
	main._level = 6
	main._recompute_stats(false)
	var dash6: float = main._player.dash_cooldown_mult
	var jump6: float = main._jump_cd(10.0)
	main._level = 7
	main._recompute_stats(false)
	check("l7 live dash and jump cooldowns drop 20",
		is_equal_approx(main._player.dash_cooldown_mult,
			dash6 * 0.8)
		and is_equal_approx(main._jump_cd(10.0), jump6 * 0.8),
		[dash6, main._player.dash_cooldown_mult,
			jump6, main._jump_cd(10.0)])
	# L9 regen live: 5 HP/s, capped, dead stays dead.
	main._level = 9
	main._recompute_stats(false)
	main._player_health.health = main._max_health - 20.0
	main._tick_hp_regen(2.0)
	check("l9 regen ticks 5 per second",
		is_equal_approx(main._player_health.health,
			main._max_health - 10.0),
		main._player_health.health)
	main._tick_hp_regen(100.0)
	check("regen caps at max", main._player_health.health
		== main._max_health, main._player_health.health)
	main._player_health.health = 0.0
	main._tick_hp_regen(10.0)
	check("regen never revives", main._player_health.health == 0.0)
	main._player_health.health = main._max_health
	# Rival parity: same table. Rival dash cd drops at
	# L7, passive armor stacks on base, regen ticks.
	var rival: Node3D = main._rivals[0]
	var arch: String = main._rival_archetype(0)
	main._apply_rival_mobility(rival, arch, 6)
	var rdash6: float = rival.dash_cooldown
	main._apply_rival_mobility(rival, arch, 7)
	check("rival l7 dash cooldown parity",
		is_equal_approx(rival.dash_cooldown, rdash6 * 0.8),
		[arch, rdash6, rival.dash_cooldown])
	rival.set_meta("level", 9)
	main._apply_rival_relics(0, 100.0)
	var ClassWeapons := load("res://game/class_weapons.gd")
	check("rival passive armor parity",
		is_equal_approx(float(rival.health_node.armor),
			ClassWeapons.base_armor(arch)
			+ AutoLevels.effect(arch, 9, "armor")),
		[arch, rival.health_node.armor])
	rival.health_node.health = rival.health_node.max_health - 20.0
	var before: float = rival.health_node.health
	main._tick_rivals(1.0)
	var rate: float = AutoLevels.effect(arch, 9, "hp_regen")
	check("rival l9 regen parity ticks",
		rival.health_node.health >= before + rate * 0.9
		and rival.health_node.health <= before + rate + 6.0,
		[arch, before, rival.health_node.health, rate])
	# Click detail live at L10: nine named rows, tap
	# Seismic, guts name both cooldowns.
	main._level = 10
	main._toggle_skill_panel()
	var rows: Array = []
	var detail_label: Label = null
	for child in main._panel_box.get_children():
		if child is Button and child.text.begins_with("Lv"):
			rows.append(child)
		if child is Label and child.name == "PassiveDetail":
			detail_label = child
	check("panel nine named passive rows",
		rows.size() == 9 and detail_label != null
		and "Bulwark" in rows[8].text, rows.size())
	if rows.size() == 9:
		rows[5].pressed.emit()
	check("panel click seismic detail both cooldowns",
		detail_label != null and "Seismic" in detail_label.text
		and "both -20%" in detail_label.text,
		detail_label.text if detail_label else "none")
	print("failures: ", failures)
	quit(1 if failures else 0)

extends SceneTree
## Micheal: Atlas at level 4, XP pickup sounds like it collects
## but the bar is not moving toward level 5. Real orbs, real
## magnet tick, real bar fill, Normal 35x threshold (140 at level 4).
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
func tick_orbs(main: Node, seconds: float) -> void:
	var steps := int(seconds * 30.0)
	for i in steps:
		main._tick_orbitals(1.0 / 30.0)
		if main._xp_orbs.is_empty():
			break
func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	for i in 120:
		if main._player.is_on_floor(): break
		await physics_frame
	# Reach level 4 exactly: 35 + 70 + 105.
	main._meta.difficulty = 0
	main._collect_xp(35 + 70 + 105)
	check("atlas level4 xp0", main._level == 4 and main._xp == 0, [main._level, main._xp])
	main._update_phase(false, 0.0)
	var fill: ColorRect = main.get_meta("xp_center_fill", null)
	check("bar empty at level4 start", fill != null and fill.size.x == 0.0, fill.size if fill else null)
	# One creature kill worth of orbs at his feet: 12 XP.
	main._gain_xp(12, main._player.global_position)
	check("orbs spawned not instant", main._xp == 0 and main._xp_orbs.size() == 2, [main._xp, main._xp_orbs.size()])
	tick_orbs(main, 3.0)
	check("orbs collected xp12", main._xp == 12 and main._xp_orbs.is_empty(), [main._xp, main._xp_orbs.size()])
	main._update_phase(false, 0.0)
	var expect_w := 143.0 * 12.0 / 140.0
	check("bar segment moves 12/140", fill != null and absf(fill.size.x - expect_w) < 0.5, [fill.size if fill else null, expect_w])
	# Cap case (the stall): orbs scattered far away to the 32 cap, then XP
	# earned at his feet must still collect, not merge into a
	# distant oldest orb and freeze the bar.
	for i in 64:
		main._gain_xp(1, main._player.global_position + Vector3(40, 0, 40))
	check("orb cap reached 32", main._xp_orbs.size() == 32, main._xp_orbs.size())
	var xp_before_cap: int = main._xp
	main._gain_xp(12, main._player.global_position)
	tick_orbs(main, 3.0)
	check("xp at cap still collects", main._xp > xp_before_cap, [xp_before_cap, main._xp, main._xp_orbs.size()])
	# Clear the field, set exact remainder, finish the level.
	for entry in main._xp_orbs.duplicate():
		entry["node"].queue_free()
	main._xp_orbs.clear()
	main._level = 4
	main._xp = 12
	# Rest of the level: 128 more XP in orbs reaches level 5.
	main._gain_xp(128, main._player.global_position)
	tick_orbs(main, 5.0)
	check("level5 reached xp0", main._level == 5 and main._xp == 0, [main._level, main._xp, main._xp_orbs.size()])
	main._update_phase(false, 0.0)
	check("level5 class jump unlocked", main._touch.jump_class_unlocked)
	var label: Label = main.get_meta("xp_level_label", null)
	check("badge shows 5", label != null and label.text == "5", label.text if label else null)
	# Display root: center-out fill hid behind the badge.
	main._level = 4
	main._xp = 1
	main._update_phase(false, 0.0)
	var fill_r: ColorRect = main.get_meta("xp_center_fill_r", null)
	check("1xp segments visible flanking badge", fill != null and fill_r != null and fill.size.x >= 6.0 and fill_r.size.x >= 6.0 and fill.position.x + fill.size.x <= 271.0 and fill_r.position.x >= 321.0, [fill.size if fill else null, fill_r.size if fill_r else null])
	# Standing sucking up at his feet (Micheal exact): orbs
	# magnet in, XP lands, popup numbers it. Magnet distance
	# untouched at 4.5 per his word.
	main._xp = 0
	main._gain_xp(12, main._player.global_position)
	tick_orbs(main, 3.0)
	check("standing collect xp12", main._xp == 12 and main._xp_orbs.is_empty(), [main._xp, main._xp_orbs.size()])
	var saw_popup := false
	for entry in main._popups:
		if entry["node"].text in ["+12", "+10"]: saw_popup = true
	check("collect popup +12 number only", saw_popup)
	# Bleed kill credits source for XP.
	var creature = null
	for c in main._creatures:
		if is_instance_valid(c) and c.alive: creature = c; break
	if creature:
		creature.global_position = main._player.global_position + Vector3(1, 0, 0)
		# Pin it in place: a fleeing creature dies outside
		# magnet range and its orbs sit uncollected (seed
		# dependent), which is not the credit law under test.
		if creature.brain:
			creature.brain.enabled = false
		creature.velocity = Vector3.ZERO
		creature.set_physics_process(false)
		creature.health_node.health = 0.5
		creature.health_node.last_attacker = null
		var xp_pre_bleed: int = main._xp
		var se: Node = creature.get_node_or_null("StatusEffects")
		if se == null:
			se = load("res://addons/status_effects/status_effects.gd").new()
			se.name = "StatusEffects"
			creature.add_child(se)
		se.apply_stack("bleed", 10.0, 5.0, main._player, 5, false)
		# Drive the status tick with fixed delta: headless
		# process frames run uncapped, so awaiting frames
		# gives the bleed almost no simulated time solo and
		# plenty under load. Same tick, deterministic clock.
		for i in 120:
			if not creature.alive: break
			se._process(1.0 / 60.0)
		tick_orbs(main, 3.0)
		check("bleed kill credits xp", main._xp > xp_pre_bleed, [xp_pre_bleed, main._xp])
	# Cleanup credits uncollected orbs, never deletes unpaid.
	main._gain_xp(25, main._player.global_position + Vector3(40, 0, 40))
	var xp_pre_cleanup: int = main._xp
	main._cleanup_between_acts()
	check("cleanup credits orbs", main._xp == xp_pre_cleanup + 25 and main._xp_orbs.is_empty(), [xp_pre_cleanup, main._xp])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

extends SceneTree
## Micheal: Atlas at level 4, XP pickup sounds like it collects
## but the bar is not moving toward level 5. Real orbs, real
## magnet tick, real bar fill, 65x threshold (260 at level 4).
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
	# Reach level 4 exactly: 65 + 130 + 195.
	main._collect_xp(65 + 130 + 195)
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
	var expect_w := 336.0 * 12.0 / 260.0
	check("bar fill moves 12/260", fill != null and absf(fill.size.x - expect_w) < 0.5, [fill.size if fill else null, expect_w])
	# Cap case (the stall): 64 orbs scattered far away, then XP
	# earned at his feet must still collect, not merge into a
	# distant oldest orb and freeze the bar.
	for i in 64:
		main._gain_xp(1, main._player.global_position + Vector3(40, 0, 40))
	check("orb cap reached", main._xp_orbs.size() == 64, main._xp_orbs.size())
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
	# Rest of the level: 248 more XP in orbs reaches level 5.
	main._gain_xp(248, main._player.global_position)
	tick_orbs(main, 5.0)
	check("level5 reached xp0", main._level == 5 and main._xp == 0, [main._level, main._xp, main._xp_orbs.size()])
	main._update_phase(false, 0.0)
	check("level5 class jump unlocked", main._touch.jump_class_unlocked)
	var label: Label = main.get_meta("xp_level_label", null)
	check("badge shows 5", label != null and label.text == "5", label.text if label else null)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

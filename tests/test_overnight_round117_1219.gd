extends SceneTree
## Round 117: Nightmare XP scaling audit.
## Micheal 2026-12-22: "double check nightmare player
## XP level scaling, and probably rivals as well.
## seems I level fast." Decided law: player curve
## 35/45/55/65 by difficulty, rival 45/35/25/15,
## start levels 1/2/3/5, cost to next = rate x
## current level, cap 10. Every start path must
## land on the start level, same-scene restarts
## included: a carried level reads as fast leveling.
var failures := 0
var passes := 0
func check(cond: bool, label: String) -> void:
	if cond:
		passes += 1
		print("PASS ", label)
	else:
		failures += 1
		print("FAIL ", label)
func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	# Tables and start levels, all four difficulties.
	check(main.PLAYER_XP_PER_LEVEL_BY_DIFFICULTY == [35, 45, 55, 65]
		and main.NPC_XP_PER_LEVEL_BY_DIFFICULTY == [45.0, 35.0, 25.0, 15.0]
		and main.START_LEVELS == [1, 2, 3, 5],
		"xp tables and start levels decided law")
	var rates_ok := true
	for d in 4:
		main._meta.difficulty = d
		if main._player_xp_per_level() != [35, 45, 55, 65][d] \
				or main._npc_xp_per_level() != [45.0, 35.0, 25.0, 15.0][d] \
				or main._start_level() != [1, 2, 3, 5][d]:
			rates_ok = false
	check(rates_ok, "rates read difficulty index exact")
	# Nightmare live: unlock ceiling honest, start run.
	main._meta.victories_by_difficulty = {"0": 1, "1": 1, "2": 1}
	main._meta.difficulty = 3
	main._reset_run(false)
	main._start_run("shield")
	check(main._meta.difficulty == 3
		and main._player_xp_per_level() == 65
		and main._npc_xp_per_level() == 15.0,
		"nightmare rates player 65 rival 15")
	check(main._level == 5 and main._xp == 0,
		"nightmare player starts level 5 xp 0")
	var rivals_ok: bool = not main._rivals.is_empty()
	for rival in main._rivals:
		if int(rival.get_meta("level", 0)) != 5 \
				or float(rival.get_meta("xp", -1.0)) != 0.0:
			rivals_ok = false
	check(rivals_ok, "nightmare rivals start level 5 xp 0")
	# Player threshold exact: 65 x 5 = 325 to level 6.
	main._collect_xp(324)
	check(main._level == 5 and main._xp == 324,
		"324 xp no level on nightmare")
	main._collect_xp(1)
	check(main._level == 6 and main._xp == 0,
		"325th xp levels to 6 exact")
	# Rival threshold exact through the real tick:
	# 15 x 5 = 75, passive trickle 2 xp/s included.
	var rival: Node3D = main._rivals[0]
	rival.set_meta("level", 5)
	rival.set_meta("xp", 72.9)
	main._tick_rivals(1.0)
	check(int(rival.get_meta("level", 0)) == 5,
		"rival 74.9 xp no level on nightmare")
	main._tick_rivals(0.1)
	check(int(rival.get_meta("level", 0)) == 6,
		"rival 75 xp levels to 6 exact")
	# Same-scene restart: end state carries level 9 and
	# run time; a fresh start must reset to start level,
	# never keep the old level (fast-leveling carryover).
	main._level = 9
	main._xp = 400
	main._run_time = 600.0
	main._run_over = true
	main._started = false
	main._start_run("shield")
	check(main._level == 5 and main._xp == 0,
		"same-scene restart resets player level")
	check(main._run_time == 0.0,
		"same-scene restart resets run clock")
	var rivals_reset: bool = true
	for r in main._rivals:
		if int(r.get_meta("level", 0)) != 5 \
				or float(r.get_meta("xp", -1.0)) != 0.0:
			rivals_reset = false
	check(rivals_reset, "same-scene restart resets rivals")
	print("passes: ", passes, " failures: ", failures)
	quit(1 if failures > 0 else 0)

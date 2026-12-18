extends SceneTree
## Micheal 2026-12-18: matches 4m30, day/bats/rival weights
## adjusted to the shorter clock; enemy rival at the relic
## center blocks, neutral/friend do not, player claims free
## once the center is clear and the match ends.
## Run: godot --headless --fixed-fps 60 -s tests/test_match_clock_center_block.gd
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	for act in 5:
		check("act %d is 4m30" % act,
			RunConfig.act_length(act) == 270.0,
			RunConfig.act_length(act))
	check("act1 day dusk night scaled",
		RunConfig.phase_at(0, 100.0) == "day"
		and RunConfig.phase_at(0, 180.0) == "dusk"
		and RunConfig.phase_at(0, 240.0) == "night")
	check("bats endgame at 3m30 elapsed",
		not RunConfig.endgame_active(0, 209.0)
		and RunConfig.endgame_active(0, 210.0))
	var Brain := load("res://addons/ai/brain.gd")
	check("rival weights favor center last minute",
		Brain.portal_weight(61.0) == 0.0
		and Brain.portal_weight(60.0) > 0.0
		and Brain.portal_weight(15.0) > Brain.portal_weight(60.0)
		and Brain.portal_weight(0.0) == 360.0)
	# Live center block.
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	main._portal_open = true
	main.elapsed = RunConfig.act_length(main.act)
	var ground: Vector3 = main._terrain.ground_position(0.0, 0.0, 0.1)
	main._player.global_position = ground
	var rival = main._rivals[0]
	rival.global_position = main._terrain.ground_position(2.0, 0.0, 0.1)
	for other in main._rivals.slice(1):
		other.global_position = main._terrain.ground_position(40.0, 40.0, 0.1)
	var entry: Dictionary = main._rival_entry(rival.rival_name)
	entry["disposition"] = "enemy"
	check("enemy center blocks", main._portal_blocked()
		and rival.rival_name in main._center_blockers())
	main._tick_run_loop(0.016)
	check("blocked portal does not end act", not main._act_cleared)
	entry["disposition"] = "neutral"
	check("neutral center never blocks", not main._portal_blocked())
	entry["disposition"] = "friendly"
	check("friend center never blocks", not main._portal_blocked())
	entry["disposition"] = "nemesis"
	check("nemesis center blocks", main._portal_blocked())
	# Clear the center: player claims free, act completes.
	rival.global_position = main._terrain.ground_position(30.0, 0.0, 0.1)
	check("cleared center free", not main._portal_blocked())
	main._tick_run_loop(0.016)
	check("free center completes act", main._act_cleared)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

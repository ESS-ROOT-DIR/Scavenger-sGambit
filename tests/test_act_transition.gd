extends SceneTree
func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var checks := []
	checks.append(main._transition_stage >= 0) # actual Act1 launch flow
	main._begin_act_transition(1)
	checks.append(main._transition_left == 5.0)
	main._process(0.016)
	checks.append(not paused and main._player.move_input == Vector2.ZERO)
	# Staged build queue behind the cover: setup itself is
	# chunked on a budget now, so the first tick may still be
	# inside setup; either way nothing past setup has run and
	# resources are not scattered yet.
	checks.append(main._transition_queue[0] in ["setup", "terrain"]
		and main._transition_queue[-1] == "cleanup"
		and main._nodes.size() == 0)
	for i in 34: main._tick_act_transition(1.0) # huge hitch deltas clamped
	# Each huge delta clamps to 1/30: 5 - 0.016 - 34/30 = 3.85
	# left, and reveal waits for countdown zero, queue or not.
	checks.append(main.act == 1 and not main._revealed
		and absf(main._transition_left - 3.8507) < 0.01)
	# Reveal ruling: no countdown numbers ever; loading cover and
	# panel hold the screen, HP stays base 100, music unstarted.
	for i in 90: main._tick_act_transition(0.04)
	checks.append(not main._countdown_label.visible and not main._revealed)
	checks.append(main._loading_overlay.visible and main._panel.visible
		and main._panel_id == "loading")
	checks.append(main._max_health == 100.0 and not main._act_music_started)
	print("audit world_children=", main._world.get_child_count(), " nodes=", main._nodes.size(), " creatures=", main._creatures.size(), " rivals=", main._rivals.size())
	checks.append(main._nodes.size() > 110 and main._creatures.size() > 0 and main._rivals.size() == preload("res://game/rival_roster.gd").count_for(main._meta.difficulty))
	for i in 40: main._tick_act_transition(0.04)
	checks.append(not main._countdown_label.visible and main._transition_stage == -1
		and main._revealed and not main._loading_overlay.visible
		and not main._panel.visible and main._act_music_started)
	var fails := checks.count(false)
	print("act transition pin: %d PASS %d FAIL" % [checks.size()-fails, fails])
	quit(1 if fails else 0)

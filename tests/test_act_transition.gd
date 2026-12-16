extends SceneTree
func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._begin_act_transition(1)
	var checks := []
	checks.append(main._transition_left == 5.0)
	checks.append(main._world.get_child_count() == 0)
	main._tick_act_transition(1.1)
	checks.append(main.act == 1 and main._nodes.size() == 110)
	main._tick_act_transition(1.0)
	checks.append(main._countdown_label.visible and main._countdown_label.text == "3")
	main._tick_act_transition(1.0)
	checks.append(main._countdown_label.text == "2")
	main._tick_act_transition(1.0)
	checks.append(main._countdown_label.text == "1")
	main._tick_act_transition(1.0)
	checks.append(not main._countdown_label.visible and main._transition_stage == -1)
	var fails := checks.count(false)
	print("act transition pin: %d PASS %d FAIL" % [checks.size()-fails, fails])
	quit(1 if fails else 0)

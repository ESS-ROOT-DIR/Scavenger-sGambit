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
	checks.append(main._world.get_child_count() == 0)
	for i in 34: main._tick_act_transition(1.0) # huge hitch deltas clamped
	checks.append(main.act == 1 and main._nodes.size() == 0) # world before resources
	for i in 30: main._tick_act_transition(0.04)
	checks.append(main._countdown_label.visible and main._countdown_label.text == "3")
	for i in 30: main._tick_act_transition(0.04)
	checks.append(main._countdown_label.text == "2")
	for i in 30: main._tick_act_transition(0.04)
	checks.append(main._countdown_label.text == "1")
	print("audit world_children=", main._world.get_child_count(), " nodes=", main._nodes.size(), " creatures=", main._creatures.size(), " rivals=", main._rivals.size())
	checks.append(main._nodes.size() == 110 and main._creatures.size() > 0 and main._rivals.size() == 7)
	for i in 40: main._tick_act_transition(0.04)
	checks.append(not main._countdown_label.visible and main._transition_stage == -1)
	var fails := checks.count(false)
	print("act transition pin: %d PASS %d FAIL" % [checks.size()-fails, fails])
	quit(1 if fails else 0)

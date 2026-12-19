extends SceneTree
## Countdown gate truth: attack refused during transition,
## held input released at begin and go, attack works after go.
## Positive control: held-through-countdown must not fire; if
## gate removed, cooldown would be set and this fails.
var failures := 0
func check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok: failures += 1
func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._transition_stage = -1
	main.build_act(0)
	await process_frame
	main._started = true
	main._run_over = false
	# Held through countdown: begin releases.
	main._touch.attack_held = true
	main._begin_act_transition(1)
	check("release_all at begin", not main._touch.attack_held)
	# Attack refused during transition.
	main._attack_cooldown = 0.0
	main._try_attack()
	check("attack refused during countdown", main._attack_cooldown == 0.0)
	# Held again, go releases.
	main._touch.attack_held = true
	main._transition_left = 0.0
	var guard := 0
	while main._transition_stage >= 0 and guard < 600:
		main._tick_act_transition(0.016)
		guard += 1
	check("release_all at go", not main._touch.attack_held)
	check("transition done", main._transition_stage == -1)
	# Attack works after go.
	main._attack_cooldown = 0.0
	main._try_attack()
	check("attack works after go", main._attack_cooldown > 0.0)
	print("failures: ", failures)
	quit(1 if failures else 0)

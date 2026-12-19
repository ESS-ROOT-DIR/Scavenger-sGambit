extends SceneTree
## Countdown/build pins (Micheal 2026-12-18): countdown skipped
## after Act 1, lag nearly froze 2 s into Act 2. Root was
## synchronous terrain build inside one transition stage.
## Build now queues one step per frame, terrain rows on a 10 ms
## budget, reveal waits for timer AND queue.
## Run: godot --headless --fixed-fps 60 -s tests/test_countdown_build.gd

var failures := 0
var checks := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	checks += 1
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func run_transition(main: Node) -> Dictionary:
	var labels: Array = []
	var max_tick_ms := 0
	var ticks := 0
	while main._transition_stage >= 0 and ticks < 600:
		var t0 := Time.get_ticks_msec()
		main._tick_act_transition(0.04)
		max_tick_ms = maxi(max_tick_ms, Time.get_ticks_msec() - t0)
		var label: String = main._loading_timer_label.text
		if labels.is_empty() or labels[-1] != label:
			labels.append(label)
		ticks += 1
	return {"labels": labels, "max_tick_ms": max_tick_ms,
		"ticks": ticks, "queue": main._transition_queue.size()}

func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	check("transition queue armed with build steps",
		main._transition_queue.size() == 8, main._transition_queue)
	var first := run_transition(main)
	check("act1 countdown shows 5 down to 1, no skip",
		first["labels"] == ["5", "4", "3", "2", "1"], first["labels"])
	check("act1 no transition tick freezes",
		int(first["max_tick_ms"]) < 400, first["max_tick_ms"])
	check("act1 reveal only after queue empty",
		main._transition_stage < 0 and int(first["queue"]) == 0
		and main._revealed)
	# Act 2 entry: the reported freeze/skip path.
	main._complete_act()
	main._advance_act() # relic screen Continue path
	check("act2 transition armed", main._transition_stage >= 0
		and main._transition_queue.size() == 8,
		main._transition_queue)
	var second := run_transition(main)
	check("act2 countdown shows 5 down to 1, no skip",
		second["labels"] == ["5", "4", "3", "2", "1"],
		second["labels"])
	check("act2 no transition tick freezes",
		int(second["max_tick_ms"]) < 400, second["max_tick_ms"])
	check("act2 revealed built", main.act == 1 and main._revealed
		and main._nodes.size() > 80, [main.act, main._nodes.size()])
	print("countdown build pin: %d PASS %d FAIL"
		% [checks - failures, failures])
	quit(1 if failures > 0 else 0)

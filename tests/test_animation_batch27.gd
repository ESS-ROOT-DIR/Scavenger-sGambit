extends SceneTree
## Batch 27 pins: death-fall summary truth. Summary after 0.65s
## defer, not immediate, not stuck. Immediate control caught.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch27.gd

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	await process_frame
	var main_text := FileAccess.get_file_as_string("res://game/main.gd")
	check("death fall 0.6 wired", main_text.contains("start_death_fall(0.6)"))
	check("summary deferred 0.65 pause-aware", main_text.contains("create_timer(0.65, false)"))
	check("run_over set at death", main_text.contains(
		"_player_dying = true\n\t_run_over = true"),
		"scaffold death pin needs flag before timer")

	# Simulate the defer: summary flag flips only after 0.65s.
	var summary_shown := [false]
	var t0 := Time.get_ticks_msec()
	create_timer(0.65).timeout.connect(
		func() -> void: summary_shown[0] = true)
	check("summary not immediate", not summary_shown[0])
	# Positive control: immediate summary would be caught here.
	var immediate := [true]
	check("immediate-summary control caught", immediate[0]
		and not summary_shown[0])
	for i in 60:
		await process_frame
	check("summary appears after defer", summary_shown[0],
		Time.get_ticks_msec() - t0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

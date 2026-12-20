extends SceneTree
const GameClock := preload(
	"res://addons/game_clock/game_clock.gd")
## Game clock eyes-on: Atlas leap fired, half its
## cooldown burned in game time, pause panel open
## over a real wait. The jump medallion arc must
## still read half, not refilled by wall time.
## xvfb-run godot --resolution 1280x720 -s tests/game_clock_pause_shot.gd
func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	for i in 12:
		await physics_frame
	main._level = 5
	main.set_meta("leap_cd", 0.0)
	main._on_jump()
	var total := GameClock.remaining(
		float(main.get_meta("leap_cd", 0.0)))
	GameClock.tick(total * 0.5)
	main._update_phase(true)
	var frac_before: float = main._touch.cooldowns["jump"]
	main._show_pause_panel()
	await create_timer(1.5).timeout
	for i in 6:
		await process_frame
	main._update_phase(true)
	var frac_after: float = main._touch.cooldowns["jump"]
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/game_clock_pause.png")
	print("GAME CLOCK PAUSE SHOT frac_before=", frac_before,
		" frac_after_pause=", frac_after,
		" leap_left=", GameClock.remaining(
			float(main.get_meta("leap_cd", 0.0))))
	quit(0)

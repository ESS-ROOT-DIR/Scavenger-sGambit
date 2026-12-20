extends SceneTree
const GameClock := preload(
	"res://addons/game_clock/game_clock.gd")
## Pause bypass cluster (audit 2026-12-19): game AND music
## pause when paused (Micheal), but touch input runs under
## the ALWAYS layer and _on_jump/_on_dash/_try_attack had no
## menu gate, so abilities fired on a frozen world. Auto
## heal/craft, the dash buffer, and the bomber rocket
## multiplier also ran in _process before the pause return,
## and gameplay SceneTreeTimers fired during pause.
## Behavior pin: paused means nothing fires; unpaused
## positive controls prove the same calls still work.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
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
	for i in 10:
		await physics_frame
	main._level = 5
	main.set_meta("leap_cd", 0.0)
	# Positive control: unpaused jump is the heroic leap.
	main._on_jump()
	check("unpaused jump fires leap",
		float(main.get_meta("leap_cd", 0.0)) > 0.0,
		main.get_meta("leap_cd", 0.0))
	main.set_meta("leap_cd", 0.0)
	main._player._dash_cooldown = 0.0
	main._attack_cooldown = 0.0
	# Open the real pause panel; the world freezes.
	main._show_pause_panel()
	await process_frame
	await process_frame
	check("pause panel pauses tree", paused)
	main._on_jump()
	check("paused jump does not leap",
		float(main.get_meta("leap_cd", 0.0)) == 0.0,
		main.get_meta("leap_cd", 0.0))
	main._on_dash()
	check("paused dash does not dash",
		main._player._dash_cooldown <= 0.0,
		main._player._dash_cooldown)
	main._try_attack()
	check("paused attack does not swing",
		main._attack_cooldown <= 0.0, main._attack_cooldown)
	# Touch coordinates are live under the ALWAYS layer:
	# pressing the jump medallion must not fire either.
	var jump_at: Vector2 = main._touch.buttons()["jump"][0]
	main._touch.press_at(7, jump_at)
	check("paused touch jump does not leap",
		float(main.get_meta("leap_cd", 0.0)) == 0.0,
		main.get_meta("leap_cd", 0.0))
	main._touch.lift(7)
	# Dash buffer must not fire (or survive) into pause.
	main.set_meta("dash_buffer_until", GameClock.now() + 10.0)
	main._process(0.016)
	check("paused dash buffer does not fire",
		main._player._dash_cooldown <= 0.0
		and float(main.get_meta("dash_buffer_until", 0.0)) == 0.0,
		[main._player._dash_cooldown,
			main.get_meta("dash_buffer_until", 0)])
	# Auto-craft must not consume stock while paused.
	main._bag.add(main._items["wood"], 10)
	main._bag.add(main._items["stone"], 10)
	var wood_before: int = main._bag.count("wood")
	main._auto_craft_tick()
	check("paused auto-craft consumes nothing",
		main._bag.count("wood") == wood_before,
		[wood_before, main._bag.count("wood")])
	# Bomber rocket multiplier must not compound in pause.
	main._class_id = "bomber"
	main.set_meta("rocket_speed_until",
		GameClock.now() + 5.0)
	main._player.velocity = Vector3(2, 0, 0)
	main._process(0.016)
	main._process(0.016)
	check("paused rocket velocity unchanged",
		is_equal_approx(main._player.velocity.x, 2.0),
		main._player.velocity)
	main._class_id = "shield"
	# Gameplay timers wait out the pause: pose clear is
	# the same create_timer path as bash/grapple/bomb.
	main._pose("pause_probe", 0.05)
	await create_timer(0.25).timeout
	check("gameplay timer waits during pause",
		main._player.pose_flag == "pause_probe",
		main._player.pose_flag)
	# Resume: everything works again.
	main._resume_from_pause()
	await process_frame
	await process_frame
	check("resume unpauses tree", not paused)
	await create_timer(0.25).timeout
	check("gameplay timer fires after resume",
		main._player.pose_flag != "pause_probe",
		main._player.pose_flag)
	main._on_jump()
	check("resumed jump fires leap again",
		float(main.get_meta("leap_cd", 0.0)) > 0.0,
		main.get_meta("leap_cd", 0.0))
	print("pause bypass pin: %d PASS %d FAIL" % [13 - failures, failures])
	quit(1 if failures > 0 else 0)

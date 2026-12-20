extends SceneTree
const GameClock := preload(
	"res://addons/game_clock/game_clock.gd")
const TeamSynergyToolkit := preload(
	"res://addons/team_synergy_toolkit/team_synergy_toolkit.gd")
## Wall-clock cooldowns (overnight round seven,
## 2026-12-19): every gameplay deadline read
## Time.get_ticks_msec, so class jump cooldowns,
## phase, charm, retaliation ICD, synergy ally
## windows, talk bubbles, and the consumable GCD
## expired straight through the pause panel. Now
## they read the game clock, ticked only live and
## unpaused. Behavior pin with positive controls:
## unpaused time really expires a cooldown, paused
## real time really does not.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
func _init() -> void:
	# Pure clock: tick advances, bad deltas never do.
	var t0 := GameClock.now()
	GameClock.tick(0.5)
	check("tick advances game time",
		is_equal_approx(GameClock.now() - t0, 0.5),
		GameClock.now() - t0)
	GameClock.tick(0.0)
	GameClock.tick(-3.0)
	GameClock.tick(NAN)
	GameClock.tick(INF)
	check("bad deltas move nothing",
		is_equal_approx(GameClock.now() - t0, 0.5),
		GameClock.now() - t0)
	var dl := GameClock.deadline(2.0)
	check("deadline remaining ready math",
		is_equal_approx(GameClock.remaining(dl), 2.0)
		and not GameClock.ready(dl)
		and GameClock.ready(GameClock.now()))
	# Synergy ally window rides the game clock.
	var actor := Node3D.new()
	var ally := Node3D.new()
	ally.set_meta("synergy_ally_of", actor.get_instance_id())
	ally.set_meta("synergy_ally_until",
		TeamSynergyToolkit.now() + 12.0)
	var protected_now := TeamSynergyToolkit.protected_by(
		actor, ally)
	GameClock.tick(13.0)
	check("synergy window expires in game time",
		protected_now
		and not TeamSynergyToolkit.protected_by(actor, ally))
	actor.free()
	ally.free()
	# Live match: leap cooldown is a game deadline.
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
	main._on_jump()
	var leap_left := GameClock.remaining(
		float(main.get_meta("leap_cd", 0.0)))
	check("leap cooldown set in game time",
		leap_left > 0.0 and leap_left <= 10.0, leap_left)
	# Consumable GCD likewise.
	main._start_consumable_gcd()
	check("consumable gcd running",
		not main._consumable_ready())
	# Pause: real time passes, game time and every
	# deadline stand still.
	main._show_pause_panel()
	await process_frame
	await process_frame
	var frozen_at := GameClock.now()
	var frozen_left := GameClock.remaining(
		float(main.get_meta("leap_cd", 0.0)))
	await create_timer(0.4).timeout
	for i in 10:
		await process_frame
	check("pause freezes game clock",
		paused and GameClock.now() == frozen_at,
		[GameClock.now(), frozen_at])
	check("pause freezes leap and gcd",
		is_equal_approx(GameClock.remaining(
			float(main.get_meta("leap_cd", 0.0))), frozen_left)
		and not main._consumable_ready())
	# Resume positive control: the clock runs again
	# and game time alone expires the GCD.
	main._resume_from_pause()
	for i in 10:
		await physics_frame
	check("resume runs game clock",
		not paused and GameClock.now() > frozen_at,
		[GameClock.now(), frozen_at])
	GameClock.tick(2.0)
	check("game time expires gcd",
		main._consumable_ready())
	# Fresh run clears deadlines; clock never rewinds.
	main.set_meta("leap_cd", GameClock.deadline(10.0))
	main._start_consumable_gcd()
	var before_reset := GameClock.now()
	main._reset_run(false)
	check("fresh run clears cooldowns clock monotonic",
		float(main.get_meta("leap_cd", 0.0)) == 0.0
		and main._consumable_ready()
		and GameClock.now() >= before_reset)
	print("game clock pause pin: %d PASS %d FAIL"
		% [11 - failures, failures])
	quit(1 if failures > 0 else 0)

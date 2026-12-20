extends SceneTree
## Attacking slows movement 20% for everyone, Atlas
## included (Micheal 2026-12-20 03:53): player,
## rivals, creatures. Window is the swing/shot span,
## then movement is whole again. Motor slow cap makes
## the slowed target bite at once, no compounding.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func near(a: float, b: float) -> bool:
	return absf(a - b) < 0.001
func _init() -> void:
	# Attacker window: a real swing opens it, time closes it.
	var host := CharacterBody3D.new()
	root.add_child(host)
	var atk: Node = load("res://addons/combat/attacker.gd").new()
	host.add_child(atk)
	atk.weapon = load("res://data/weapons/axe.tres")
	check("idle not attacking, slow mult 0.80",
		not atk.is_attacking()
		and near(atk.ATTACK_MOVE_SLOW_MULT, 0.80))
	atk.mark_attacking(atk.swing_duration())
	check("swing window opens attacking",
		atk.is_attacking() and atk.attacking_left > 0.1,
		atk.attacking_left)
	atk._physics_process(10.0)
	check("window closes, movement whole", not atk.is_attacking())
	host.free()
	# Live main: player slow_mult and rival velocity both fold.
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	main._started = true
	main._player_attacker.attacking_left = 0.0
	main._tick_creatures(0.016)
	check("player idle full movement",
		near(main._player.slow_mult, 1.0), main._player.slow_mult)
	# Run starts as Atlas (shield): slowed too now.
	main._player_attacker.mark_attacking(0.3)
	main._tick_creatures(0.016)
	check("Atlas player attacking movement x0.80",
		near(main._player.slow_mult, 0.80), main._player.slow_mult)
	main._class_id = "archer"
	main._tick_creatures(0.016)
	check("player attacking movement x0.80",
		near(main._player.slow_mult, 0.80), main._player.slow_mult)
	main._class_id = "shield"
	# Bodies may carry slow metas from the live ticks above
	# (seed dependent); clear them so velocity math is the
	# attack slow alone.
	for b in main._rivals + main._creatures:
		b.set_meta("slow_mult", 1.0)
		b.set_meta("slow_left", 0.0)
		b.set_meta("monk_kick_slow_left", 0.0)
		b.set_meta("monk_melee_slow_left", 0.0)
		b.set_meta("stun_left", 0.0)
		b.set_meta("chakram_slow_stacks", [])
		b.set_meta("charmed", false)
	var rival: Node = main._rivals[1]
	rival.attacker.attacking_left = 0.0
	main._tick_creatures(0.0)
	var idle_slow: float = rival.slow_mult
	rival.attacker.mark_attacking(0.3)
	main._tick_creatures(0.0)
	check("rival attacking movement x0.80",
		near(idle_slow, 1.0) and near(rival.slow_mult, 0.80),
		[idle_slow, rival.slow_mult])
	var atlas: Node = null
	for r in main._rivals:
		if str(r.get_meta("archetype", "")) == "shield":
			atlas = r
	atlas.attacker.mark_attacking(0.3)
	main._tick_creatures(0.0)
	check("Atlas rival attacking movement x0.80",
		atlas != null and near(atlas.slow_mult, 0.80),
		atlas.slow_mult if atlas else "no atlas rival")
	# Not a rabbit: the Artemis-attraction loop overwrites
	# rabbit velocity after the attack-slow fold.
	var creature: Node = null
	for c in main._creatures:
		if c.kind != "rabbit" and c.alive:
			creature = c
			break
	creature.attacker.mark_attacking(0.3)
	main._tick_creatures(0.0)
	check("creature attacking movement x0.80",
		near(creature.slow_mult, 0.80), creature.slow_mult)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

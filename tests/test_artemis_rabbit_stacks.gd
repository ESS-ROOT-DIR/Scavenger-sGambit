extends SceneTree
## Artemis rabbit bond (Micheal 2026-12-19 scaling): NOT a
## base buff. Each live rabbit within 10m gives movement and
## attack speed: +4% cap 3 inherent, +6% cap 4 at L6, +7%
## cap 5 at L9. No rabbits near means
## base speed 1.155 and unmodified attack cadence. Rabbits
## are attracted from 25m but only grant stacks inside 10m.
## Run: godot --headless -s tests/test_artemis_rabbit_stacks.gd
var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name \
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func near(a: float, b: float) -> bool:
	return absf(a - b) < 0.001

func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.kept_relics_by_class = {}
	main._reset_run(false)
	main._start_run("archer")
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	main._started = true
	main._revealed = true
	# Deterministic stage: five rabbit bodies, all far away,
	# every other creature far away too.
	var rabbits: Array = []
	for creature in main._creatures:
		creature.global_position = Vector3(50, 2, 50)
		if rabbits.size() < 5:
			creature.kind = "rabbit"
			creature.health = creature.max_health
			rabbits.append(creature)
	check("five rabbit bodies staged", rabbits.size() == 5, rabbits.size())
	main._player.global_position = Vector3(0, 2, 0)
	var weapon: Resource = main._equipped
	var base_cd := float(weapon.cooldown)
	main._tick_artemis_rabbit_bonus()
	check("no rabbits: no stacks", main._artemis_rabbit_stacks == 0,
		main._artemis_rabbit_stacks)
	check("no rabbits: base speed 1.155, not buffed",
		near(main._player.speed_mult, 1.155), main._player.speed_mult)
	check("no rabbits: base attack cadence",
		near(main._swing_cooldown(weapon), base_cd)
		and near(main._player_attacker.effective_cooldown(), base_cd)
		and near(main._player_attacker.base_cooldown_mult, 1.0),
		[main._swing_cooldown(weapon),
			main._player_attacker.effective_cooldown()])
	# One rabbit at exactly 10m: +4% move, +4% attack.
	rabbits[0].global_position = Vector3(10, 2, 0)
	main._tick_artemis_rabbit_bonus()
	check("one rabbit at 10m: one stack",
		main._artemis_rabbit_stacks == 1, main._artemis_rabbit_stacks)
	check("one rabbit: speed 1.155 x1.04",
		near(main._player.speed_mult, 1.155 * 1.04),
		main._player.speed_mult)
	check("one rabbit: attack cooldown /1.04 both clocks",
		near(main._swing_cooldown(weapon), base_cd / 1.04)
		and near(main._player_attacker.effective_cooldown(),
			base_cd / 1.04),
		[main._swing_cooldown(weapon),
			main._player_attacker.effective_cooldown()])
	# Two rabbits: +8%.
	rabbits[1].global_position = Vector3(-4, 2, 0)
	main._tick_artemis_rabbit_bonus()
	check("two rabbits: speed x1.08 attack /1.08",
		main._artemis_rabbit_stacks == 2
		and near(main._player.speed_mult, 1.155 * 1.08)
		and near(main._swing_cooldown(weapon), base_cd / 1.08),
		[main._artemis_rabbit_stacks, main._player.speed_mult,
			main._swing_cooldown(weapon)])
	# Five rabbits inside at L1: counted 5, mult capped at
	# 3 stacks, +12%. Level scaling then raises bonus + cap.
	rabbits[2].global_position = Vector3(0, 2, 3)
	rabbits[3].global_position = Vector3(1, 2, 1)
	rabbits[4].global_position = Vector3(-1, 2, -1)
	main._tick_artemis_rabbit_bonus()
	check("five rabbits: counted 5 mult capped 3",
		main._artemis_rabbit_stacks == 5, main._artemis_rabbit_stacks)
	check("cap: speed x1.12 attack /1.12",
		near(main._player.speed_mult, 1.155 * 1.12)
		and near(main._swing_cooldown(weapon), base_cd / 1.12),
		[main._player.speed_mult, main._swing_cooldown(weapon)])
	# L6: +6% cap 4, five rabbits pay four stacks. Speed
	# also carries auto +4% move (L3); L9 adds no move.
	main._level = 6
	main._recompute_stats(false)
	check("level6 rabbits +6 cap4 move attack",
		near(main._player.speed_mult, 1.155 * 1.24 * 1.04)
		and near(main._swing_cooldown(weapon), base_cd / 1.24),
		[main._player.speed_mult, main._swing_cooldown(weapon)])
	# L9: +7% cap 5, all five pay; repeater cadence exempt.
	main._level = 9
	main._recompute_stats(false)
	check("level9 rabbits +7 cap5 move attack",
		near(main._player.speed_mult, 1.155 * 1.35 * 1.04)
		and near(main._swing_cooldown(weapon), base_cd / 1.35),
		[main._player.speed_mult, main._swing_cooldown(weapon)])
	var repeater: Resource = load(
		"res://data/weapons/repeater_crossbow.tres")
	var bow: Resource = load("res://data/weapons/bow.tres")
	check("repeater cadence exempt bow scales level9",
		near(main._artemis_attack_cooldown_mult(repeater, 5, 9), 1.0)
		and near(main._artemis_attack_cooldown_mult(bow, 5, 9),
			1.25 / 1.35))
	main._level = 1
	main._recompute_stats(false)
	# Rabbits leave: bonus leaves with them.
	for rabbit in rabbits:
		rabbit.global_position = Vector3(50, 2, 50)
	main._tick_artemis_rabbit_bonus()
	check("rabbits gone: back to base",
		main._artemis_rabbit_stacks == 0
		and near(main._player.speed_mult, 1.155)
		and near(main._swing_cooldown(weapon), base_cd),
		[main._artemis_rabbit_stacks, main._player.speed_mult])
	# Outside 10m grants nothing; dead and non-rabbit grant nothing.
	rabbits[0].global_position = Vector3(10.01, 2, 0)
	main._tick_artemis_rabbit_bonus()
	check("rabbit at 10.01m: no stack",
		main._artemis_rabbit_stacks == 0, main._artemis_rabbit_stacks)
	rabbits[0].global_position = Vector3(2, 2, 0)
	rabbits[0].health = 0.0
	main._tick_artemis_rabbit_bonus()
	check("dead rabbit: no stack",
		main._artemis_rabbit_stacks == 0, main._artemis_rabbit_stacks)
	rabbits[0].health = rabbits[0].max_health
	rabbits[0].kind = "rat"
	main._tick_artemis_rabbit_bonus()
	check("rat in radius: no stack",
		main._artemis_rabbit_stacks == 0, main._artemis_rabbit_stacks)
	rabbits[0].kind = "rabbit"
	# Attraction is wider than the bonus: a rabbit 15m out
	# still comes to her, it just grants no stack yet.
	rabbits[0].global_position = Vector3(15, 2, 0)
	rabbits[0].velocity = Vector3.ZERO
	rabbits[0].brain.enabled = true
	for rival in main._rivals:
		rival.global_position = Vector3(-50, 2, -50)
	main._tick_creatures(0.016)
	check("rabbit at 15m attracted, no stack yet",
		not rabbits[0].brain.enabled
		and rabbits[0].velocity.x < -4.0
		and main._artemis_rabbit_stack_count(
			main._player.global_position) == 0,
		[rabbits[0].brain.enabled, rabbits[0].velocity])
	# Rival Artemis: same bond, same cap.
	var rival_archer: Node = main._rivals[1]
	rival_archer.global_position = Vector3(20, 2, 20)
	rival_archer.set_meta("relic_move_speed", 0.0)
	for i in 3:
		rabbits[i].health = rabbits[i].max_health
		rabbits[i].global_position = Vector3(20 + i, 2, 20)
	rabbits[3].global_position = Vector3(50, 2, 50)
	rabbits[4].global_position = Vector3(50, 2, 50)
	main._tick_rivals(0.0)
	check("rival artemis: 3 stacks speed x1.12",
		near(rival_archer.speed_scale, 1.155 * 1.12),
		rival_archer.speed_scale)
	check("rival artemis: attack cooldown /1.12",
		near(rival_archer.attacker.base_cooldown_mult, 1.25 / 1.12),
		rival_archer.attacker.base_cooldown_mult)
	print("FAILURES ", failures)
	quit(1 if failures > 0 else 0)

extends SceneTree
## Artemis (Micheal): base speed 1.155, rabbit stacks only, starts with
## no jump, rope trap free as her ability: instant place, armed
## instantly, slows ONE rival 90% for 2s, CD 20s. Level 5
## entangling vines: AoE every rival in the vicinity, graded
## 90% -> 10% over 5s, CD 15s.
## Run: godot --headless -s tests/test_artemis_trap.gd
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
func trap_zones(main: Node) -> Array:
	var out: Array = []
	for z in main._class_zones:
		if str(z["kind"]) in ["rope_trap", "vines_trap"]:
			out.append(z)
	return out
func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("archer")
	finish_transition(main)
	# Traps catch foes: stage the roster as enemies, the
	# disposition checks below flip individuals.
	for r in main._rivals:
		main._rival_entry(main._rival_name_of(r))["disposition"] = "enemy"
	check("base speed 1.155 no rabbits counted yet",
		is_equal_approx(main._player.speed_mult, 1.155),
		main._player.speed_mult)
	# Level 1: jump button is the rope trap, no jump, free.
	main._player.velocity.y = 0.0
	main._on_jump()
	check("lvl1 no jump", main._player.velocity.y <= 4.0,
		main._player.velocity.y)
	var zones := trap_zones(main)
	check("rope trap placed free lvl1",
		zones.size() == 1 and str(zones[0]["kind"]) == "rope_trap"
		and str(zones[0]["owner"]) == "player", zones.size())
	check("rope CD 20", main._trap_cooldown == 20.0, main._trap_cooldown)
	main._on_jump()
	check("CD gate: second press no trap", trap_zones(main).size() == 1)
	# Armed instantly, one rival only: two rivals on the trap.
	var r0: Node3D = main._rivals[0]
	var r1: Node3D = main._rivals[1]
	var at: Vector3 = zones[0]["pos"]
	r0.global_position = at
	r1.global_position = at + Vector3(0.5, 0, 0)
	r0.set_meta("trap_slow_left", 0.0)
	r1.set_meta("trap_slow_left", 0.0)
	main._tick_new_classes(0.016)
	var slowed := int(float(r0.get_meta("trap_slow_left", 0.0)) > 0.0) \
		+ int(float(r1.get_meta("trap_slow_left", 0.0)) > 0.0)
	check("rope slows exactly one rival", slowed == 1, slowed)
	var caught: Node3D = r0 if float(r0.get_meta("trap_slow_left", 0.0)) > 0.0 else r1
	check("rope slow 90% for 2s flat",
		is_equal_approx(float(caught.get_meta("trap_slow_left")), 2.0)
		and is_equal_approx(float(caught.get_meta("trap_slow_amount")), 0.90)
		and not bool(caught.get_meta("trap_slow_decay", false)),
		[caught.get_meta("trap_slow_left"), caught.get_meta("trap_slow_amount")])
	check("rope consumed on trigger", trap_zones(main).is_empty())
	# Control: rival outside trigger radius does not spring it.
	main._trap_cooldown = 0.0
	main._on_jump()
	zones = trap_zones(main)
	for r in main._rivals:
		r.global_position = zones[0]["pos"] + Vector3(30.0, 0, 0)
	r0.global_position = zones[0]["pos"] + Vector3(4.0, 0, 0)
	r0.set_meta("trap_slow_left", 0.0)
	main._tick_new_classes(0.016)
	check("outside trigger: no slow, trap stays armed",
		float(r0.get_meta("trap_slow_left", 0.0)) == 0.0
		and trap_zones(main).size() == 1)
	main._class_zones.clear()
	# Level 5: entangling vines, AoE, CD 15.
	main._level = 5
	main._trap_cooldown = 0.0
	main._player.velocity.y = 0.0
	main._on_jump()
	zones = trap_zones(main)
	check("lvl5 vines placed, still no jump",
		zones.size() == 1 and str(zones[0]["kind"]) == "vines_trap"
		and main._player.velocity.y <= 4.0, zones.size())
	check("vines CD 15", main._trap_cooldown == 15.0, main._trap_cooldown)
	at = zones[0]["pos"]
	var r2: Node3D = main._rivals[2]
	r0.global_position = at + Vector3(1.0, 0, 0) # springs it
	r1.global_position = at + Vector3(4.5, 0, 0) # vicinity AoE
	r2.global_position = at + Vector3(8.0, 0, 0) # outside
	for r in [r0, r1, r2]:
		r.set_meta("trap_slow_left", 0.0)
	main._tick_new_classes(0.016)
	check("vines AoE: both vicinity rivals caught 5s graded",
		is_equal_approx(float(r0.get_meta("trap_slow_left")), 5.0)
		and is_equal_approx(float(r1.get_meta("trap_slow_left")), 5.0)
		and bool(r0.get_meta("trap_slow_decay", false))
		and bool(r1.get_meta("trap_slow_decay", false)),
		[r0.get_meta("trap_slow_left"), r1.get_meta("trap_slow_left")])
	check("vines outside vicinity untouched",
		float(r2.get_meta("trap_slow_left", 0.0)) == 0.0)
	check("vines consumed on trigger", trap_zones(main).is_empty())
	# Graded curve through the real creature tick: ~90% at
	# start, ~10% at the end. Round 27: the tick folds
	# into motor slow_mult (target speed), it no longer
	# multiplies live velocity per tick.
	r0.velocity = Vector3(10, 0, 0)
	r0.set_meta("trap_slow_left", 5.0)
	r0.set_meta("trap_slow_decay", true)
	main._tick_creatures(0.016)
	check("graded start ~90% reduction",
		r0.slow_mult < 0.15 and r0.velocity.x == 10.0,
		[r0.slow_mult, r0.velocity.x])
	r0.set_meta("trap_slow_left", 0.05)
	main._tick_creatures(0.016)
	check("graded end ~10% reduction",
		r0.slow_mult > 0.85 and r0.slow_mult < 0.95,
		r0.slow_mult)
	# Self-root hunt (Micheal 2026-12-19): a friendly
	# rival's entangling vines must never root the player,
	# and player vines must never root friend/neutral.
	main._class_zones.clear()
	for r in main._rivals:
		r.global_position = main._player.global_position + Vector3(30, 0, 0)
		r.set_meta("trap_slow_left", 0.0)
	main._rival_entry(main._rival_name_of(r1))["disposition"] = "friend"
	main._player.set_meta("trap_slow_left", 0.0)
	main._class_zones.append({"pos": main._player.global_position,
		"left": 12.0, "radius": 2.5, "kind": "vines_trap",
		"owner": "rival", "owner_body": r1})
	main._tick_new_classes(0.016)
	check("friendly vines never root player",
		float(main._player.get_meta("trap_slow_left", 0.0)) == 0.0
		and trap_zones(main).size() == 1,
		main._player.get_meta("trap_slow_left", 0.0))
	main._class_zones.clear()
	main._level = 5
	main._trap_cooldown = 0.0
	main._on_jump()
	zones = trap_zones(main)
	at = zones[0]["pos"]
	main._rival_entry(main._rival_name_of(r2))["disposition"] = "neutral"
	r0.global_position = at + Vector3(1.0, 0, 0)
	r1.global_position = at + Vector3(2.0, 0, 0)
	r2.global_position = at + Vector3(3.0, 0, 0)
	for r in [r0, r1, r2]:
		r.set_meta("trap_slow_left", 0.0)
	main._tick_new_classes(0.016)
	# Micheal 2026-12-20 supersedes neutral-spared:
	# Iris walked through rope trap un-CCd. Neutral
	# caught, friend still spared.
	check("player vines root enemy and neutral, friend spared",
		float(r0.get_meta("trap_slow_left", 0.0)) > 0.0
		and float(r1.get_meta("trap_slow_left", 0.0)) == 0.0
		and float(r2.get_meta("trap_slow_left", 0.0)) > 0.0,
		[r0.get_meta("trap_slow_left"), r1.get_meta("trap_slow_left"),
			r2.get_meta("trap_slow_left")])
	# Positive control: enemy rival vines still root player.
	main._class_zones.clear()
	for r in main._rivals:
		r.global_position = main._player.global_position + Vector3(30, 0, 0)
	main._player.set_meta("trap_slow_left", 0.0)
	main._class_zones.append({"pos": main._player.global_position,
		"left": 12.0, "radius": 2.5, "kind": "vines_trap",
		"owner": "rival", "owner_body": r0})
	main._tick_new_classes(0.016)
	check("control: enemy vines root player",
		is_equal_approx(float(main._player.get_meta("trap_slow_left", 0.0)), 5.0),
		main._player.get_meta("trap_slow_left", 0.0))
	# Owner standing in own trap: never self-rooted.
	main._class_zones.clear()
	main._player.set_meta("trap_slow_left", 0.0)
	r0.set_meta("trap_slow_left", 0.0)
	for r in main._rivals:
		if r != r0:
			r.global_position = r0.global_position + Vector3(30, 0, 0)
	main._class_zones.append({"pos": r0.global_position,
		"left": 12.0, "radius": 2.5, "kind": "vines_trap",
		"owner": "rival", "owner_body": r0})
	main._tick_new_classes(0.016)
	check("owner never self-rooted",
		float(r0.get_meta("trap_slow_left", 0.0)) == 0.0
		and trap_zones(main).size() == 1,
		r0.get_meta("trap_slow_left", 0.0))
	main._class_zones.clear()
	# Roof hunt (Micheal 2026-12-19): ground vines
	# sprung by a ground foe never root a foe on a
	# roof inside the old 5m sphere; same-level foe
	# in the AoE still roots (positive control).
	for r in main._rivals:
		r.global_position = main._player.global_position + Vector3(30, 0, 0)
		r.set_meta("trap_slow_left", 0.0)
	main._rival_entry(main._rival_name_of(r2))["disposition"] = "enemy"
	r0.global_position = main._player.global_position + Vector3(1, 0, 0)
	r1.global_position = main._player.global_position + Vector3(2, 4.0, 0)
	r2.global_position = main._player.global_position + Vector3(4.5, 0, 0)
	main._class_zones.append({"pos": main._player.global_position,
		"left": 12.0, "radius": 2.5, "kind": "vines_trap",
		"owner": "player", "owner_body": main._player})
	main._tick_new_classes(0.016)
	check("roof foe above ground vines not rooted",
		float(r1.get_meta("trap_slow_left", 0.0)) == 0.0,
		r1.get_meta("trap_slow_left", 0.0))
	check("control: ground foe in AoE rooted",
		float(r2.get_meta("trap_slow_left", 0.0)) > 0.0,
		r2.get_meta("trap_slow_left", 0.0))
	main._class_zones.clear()
	# Rival Artemis parity: no jump at any level.
	var archer_rival: Node3D = main._rivals[1]
	main._apply_rival_mobility(archer_rival, "archer", 1)
	check("rival archer lvl1 no jump", not archer_rival.abilities.can_jump)
	main._apply_rival_mobility(archer_rival, "archer", 5)
	check("rival archer lvl5 no jump", not archer_rival.abilities.can_jump)
	# Positive control: another class still jumps at level 1.
	main._class_id = "shield"
	main._level = 1
	main._player.velocity.y = 0.0
	main._player._air_jumps_left = 1
	main._on_jump()
	check("control: shield lvl1 jumps", main._player.velocity.y > 4.0,
		main._player.velocity.y)
	print("test_artemis_trap failures: ", failures)
	quit(1 if failures else 0)

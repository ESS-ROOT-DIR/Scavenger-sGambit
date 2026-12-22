extends SceneTree
## Round ninety-nine (Micheal 2026-12-22, urgent):
## chest rerolled a relic into Blink Strike already
## in the bag, same, cannot use. Gut random rerolls:
## the chest has no authority over the player kit.
## Fire damage slows enemies 50%, stacking.

var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func _main() -> Node3D:
	var main: Node3D = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.build_act(0)
	await process_frame
	main._start_run("bomber")
	main._transition_stage = -1
	main._transition_left = 0.0
	main._transition_queue.clear()
	main._started = true
	main._revealed = true
	main._run_over = false
	main._panel.visible = false
	main._panel_id = ""
	paused = false
	main._restore_player_body()
	return main

func _body(team: String) -> Node3D:
	var body := Node3D.new()
	root.add_child(body)
	var health: Node = load(
		"res://addons/combat/health.gd").new()
	health.name = "Health"
	health.max_health = 500.0
	health.health = 500.0
	health.team = team
	body.add_child(health)
	return body

func _run() -> void:
	var m := await _main()
	# At active cap: chest event never rerolls,
	# removes, or replaces a kit relic.
	var cap: int = m._meta.relic_cap()
	var kit: Array = []
	for r in m._relics:
		if kit.size() >= cap:
			break
		kit.append(r.id)
	m._run_relics = kit.duplicate()
	var before: Array = kit.duplicate()
	var lines: Array = []
	for i in 12:
		lines.append(m._chest_relic_event())
	check("chest never rerolls player kit",
		m._run_relics == before, [before, m._run_relics, lines])
	# Owned in bag, inactive: chest never grants
	# the same relic again.
	var owned: Array = ["blink_strike", "glass_cannon",
		"blood_pact", "feather_step", "orbiting_blades"]
	m._meta.class_relics[m._class_id] = owned.duplicate()
	m._run_relics = []
	var granted_same := false
	for i in 24:
		m.act = i % 4
		m._meta.class_relics[m._class_id] = owned.duplicate()
		m._run_relics = []
		m._chest_relic_event()
		for id in m._run_relics:
			if id in owned:
				granted_same = true
	check("chest never grants owned bag relic",
		not granted_same, [m._run_relics,
		m._meta.relics_for_class(m._class_id).size(),
		owned.size(), m._class_id])
	# Under cap, unowned: chest still grants.
	m._meta.class_relics[m._class_id] = []
	m._run_relics = []
	m._chest_relic_event()
	check("chest still grants new relic under cap",
		m._run_relics.size() == 1, m._run_relics)
	m.queue_free()
	await process_frame
	await process_frame
	# Fire damage: 50% slow, own stacking slot.
	var foe := _body("rival:tester")
	var src := _body("player")
	var fh: Node = foe.get_node("Health")
	fh.take_hit({"damage": 10.0, "kind": "fire",
		"mode": "melee", "team": "player", "from": src})
	check("fire damage slows 50 percent",
		absf(float(foe.get_meta("fire_slow_amount", 0.0))
			- 0.5) < 0.01
		and float(foe.get_meta("fire_slow_left", 0.0)) > 0.0,
		[foe.get_meta("fire_slow_amount", 0.0),
		foe.get_meta("fire_slow_left", 0.0)])
	var slow: GDScript = load(
		"res://addons/slow_toolkit/slow_toolkit.gd")
	slow.apply_stacking(foe, "trap", 2.0, 0.5)
	var mult: float = slow.tick_stacking_mult(foe, 0.01)
	check("fire slow stacks with trap slow",
		mult < 0.30, mult)
	# Blast (Vulcan bombs) is fire damage.
	var foe2 := _body("rival:tester")
	foe2.get_node("Health").take_hit({"damage": 20.0,
		"kind": "blunt", "mode": "melee", "team": "player",
		"from": src, "blast": true})
	check("blast slows 50 percent",
		absf(float(foe2.get_meta("fire_slow_amount", 0.0))
			- 0.5) < 0.01,
		foe2.get_meta("fire_slow_amount", 0.0))
	# Same team fire never slows.
	var ally := _body("player")
	ally.get_node("Health").take_hit({"damage": 10.0,
		"kind": "fire", "mode": "melee", "team": "player",
		"from": src})
	check("friendly fire does not slow",
		float(ally.get_meta("fire_slow_left", 0.0)) <= 0.0,
		ally.get_meta("fire_slow_left", 0.0))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

func _init() -> void:
	_run()

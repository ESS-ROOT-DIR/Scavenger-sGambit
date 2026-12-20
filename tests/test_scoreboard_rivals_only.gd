extends SceneTree
## Scoreboard player total damage is rivals only (Micheal):
## creature damage never inflates per-act or TOTAL player damage.
## Lifetime class damage still counts everything.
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
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 0
	main._meta.kept_relics_by_class = {}
	main._meta.class_stats = {}
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	main._scoreboard.clear()
	var rival: Node3D = main._rivals[0]
	var creature: Node3D = main._creatures[0]
	# Creature damage first: board and lifetime both zero
	# (rivals-only law, Micheal 2026-12-19).
	main._score_damage(50.0, {"from": main._player}, creature)
	var row: Dictionary = main._scoreboard.get("Act 1", {})
	check("creature damage not on scoreboard",
		float(row.get("player_damage", 0.0)) == 0.0, row)
	check("lifetime damage rivals only, creature zero",
		float(main._meta.class_stats.get("shield", {})
			.get("damage", 0.0)) == 0.0, main._meta.class_stats)
	# Rival damage lands per-act and TOTAL.
	main._score_damage(30.0, {"from": main._player}, rival)
	main._score_damage(20.0, {"from": main._player}, creature)
	row = main._scoreboard["Act 1"]
	check("player damage rivals only per act",
		float(row["player_damage"]) == 30.0, row)
	var totals: Dictionary = main._scoreboard_totals()
	check("player damage rivals only total",
		float(totals["player_damage"]) == 30.0, totals)
	# Per-rival dealt agrees with the total.
	var arch := str(rival.get_meta("archetype"))
	check("per rival dealt agrees",
		float(row["rivals"][arch]["dealt"]) == 30.0, row)
	# Rival damage to player unchanged.
	main._score_damage(12.0, {"from": rival}, main._player)
	check("rival damage to player unchanged",
		float(main._scoreboard["Act 1"]["rival_damage"]) == 12.0)
	print("failures: ", failures)
	quit(1 if failures else 0)

extends SceneTree
## Class economy lifetime stats (Micheal 2026-12-19):
## shards and premium (gems) earned by class, plus the
## audit set gold/runs/victories/acts/farmed/damage taken.
## Recorded where the wallet moves, actual paid amounts.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
func _init() -> void:
	var ClassStats = load("res://game/class_stats.gd")
	# Legacy row (pre-economy save) fills new keys at zero,
	# junk and negatives clean, unknown class dropped.
	var state: Dictionary = ClassStats.clean({
		"shield": {"damage": 10, "kills": 2},
		"monk": {"shards_earned": -5, "premium_earned": "x",
			"gold_earned": 40},
		"bogus": {"shards_earned": 99}})
	check("legacy clean fills economy keys",
		int(state["shield"]["shards_earned"]) == 0
		and int(state["shield"]["premium_earned"]) == 0
		and int(state["monk"]["shards_earned"]) == 0
		and int(state["monk"]["premium_earned"]) == 0
		and int(state["monk"]["gold_earned"]) == 40
		and not state.has("bogus"), state)
	ClassStats.record(state, "monk", "premium_earned", 7)
	ClassStats.record(state, "bogus", "premium_earned", 7)
	ClassStats.record(state, "monk", "not_a_stat", 7)
	var legacy: Dictionary = ClassStats.clean(
		{"shield": {"deaths": 4, "runs": 1}})
	check("legacy deaths squash runs to truth",
		int(legacy["shield"]["runs"]) == 4, legacy)
	ClassStats.record(legacy, "shield", "deaths", 1)
	check("death never outruns runs",
		int(legacy["shield"]["deaths"]) == 5
		and int(legacy["shield"]["runs"]) == 5, legacy)
	check("record known only",
		int(state["monk"]["premium_earned"]) == 7, state)

	# Live: earn points move wallet, run stats, lifetime
	# together, at the actual paid amount.
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 0
	main._meta.class_stats = {}
	main._reset_run(false)
	main._start_run("monk")
	finish_transition(main)
	var row: Dictionary = main._meta.class_stats["monk"]
	check("run recorded for class", int(row["runs"]) == 1, row)
	var shards_before: int = main._meta.shards
	main._earn_shards(10, "act")
	check("shards earned = wallet delta",
		int(row["shards_earned"]) == main._meta.shards - shards_before
		and int(row["shards_earned"]) > 0
		and int(main._stats["shards"]) == int(row["shards_earned"]),
		[row, main._meta.shards - shards_before])
	var gold_before: int = main._meta.gold
	var gems_before: int = main._meta.gems
	main._earn_gold_class(123)
	main._earn_premium_class(4)
	check("gold and premium earned by class",
		int(row["gold_earned"]) == 123
		and main._meta.gold - gold_before == 123
		and int(row["premium_earned"]) == 4
		and main._meta.gems - gems_before == 4, row)
	# Positive control: zero/negative grants pay and record
	# nothing, so the checks above are not vacuous.
	main._earn_gold_class(0)
	main._earn_premium_class(-3)
	main._earn_shards(0, "act")
	check("zero grants record nothing",
		int(row["gold_earned"]) == 123
		and int(row["premium_earned"]) == 4
		and main._meta.gold - gold_before == 123, row)
	# Damage taken lifetime, rivals only.
	main._score_damage(15.0, {"from": main._rivals[0]}, main._player)
	check("damage taken recorded",
		int(row["damage_taken"]) == 15, row)
	main._score_damage(40.0, {"from": main._creatures[0]},
		main._player)
	check("animal damage taken never counts",
		int(row["damage_taken"]) == 15, row)
	# Damage dealt lifetime, rivals only too.
	main._score_damage(25.0, {"from": main._player},
		main._rivals[0])
	check("damage dealt rival recorded",
		int(row["damage"]) == 25, row)
	main._score_damage(60.0, {"from": main._player},
		main._creatures[0])
	check("animal damage dealt never counts",
		int(row["damage"]) == 25, row)
	var kills_before := int(row["kills"])
	main._creatures[0].health_node.last_attacker = main._player
	main._on_creature_died(main._creatures[0])
	check("animal kill never counts",
		int(row["kills"]) == kills_before, row)
	# Act clear and victory wiring.
	main._complete_act()
	check("act cleared recorded",
		int(row["acts_cleared"]) == 1, row)
	main._end_run(true)
	check("victory recorded",
		int(row["victories"]) == 1, row)
	# Persistence: economy survives save/load, wipe clears.
	main._meta.save_meta()
	var Meta = load("res://game/meta.gd")
	var back = Meta.new()
	back.load_meta()
	var brow: Dictionary = back.class_stats.get("monk", {})
	check("economy persists save/load",
		int(brow.get("gold_earned", 0)) == int(row["gold_earned"])
		and int(brow.get("premium_earned", 0)) == 4
		and int(brow.get("shards_earned", 0))
			== int(row["shards_earned"])
		and int(brow.get("victories", 0)) == 1, brow)
	back.wipe(0, false)
	check("wipe clears economy", back.class_stats.is_empty())
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

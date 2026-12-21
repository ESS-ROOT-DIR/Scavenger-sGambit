extends SceneTree
## Round eighty-two (Micheal 2026-12-21 13:30 EST):
## "nemesis is free loot if you win. beating act
## four unlocks next difficulty. only divergence
## is you must beat nightmare nemesis to prestige."
## Before: victory recorded only in _end_run(true),
## so dying or timing out in the arena after
## clearing Act 4 revoked the difficulty unlock,
## and a Nightmare extract opened prestige with
## no nemesis kill at all.
const Prestige := preload("res://game/prestige.gd")
const NemesisAct5 := preload(
	"res://game/nemesis_act5.gd")
var failures := 0
func check(n: String, ok: bool,
		d: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + n
		+ ("" if ok else " " + str(d)))
	if not ok: failures += 1
func _init() -> void:
	await process_frame
	# Prestige divergence, pure record: a Nightmare
	# Act Four win alone is not prestige.
	var act4_only := {"victories": 1,
		"victories_by_difficulty": [0, 0, 0, 1],
		"classes_won": ["shield"],
		"nightmare_nemesis_wins": 0}
	check("nightmare act4 alone no prestige",
		Prestige.tier_of(act4_only) == 0
		and not Prestige.first_gate_met(act4_only),
		Prestige.tier_of(act4_only))
	var nemesis_down := act4_only.duplicate()
	nemesis_down["nightmare_nemesis_wins"] = 1
	check("nightmare nemesis kill opens prestige",
		Prestige.tier_of(nemesis_down) == 1
		and Prestige.first_gate_met(nemesis_down),
		Prestige.tier_of(nemesis_down))
	# Positive control: full legend record with the
	# nemesis kill still reaches tier five.
	var legend := {"victories": 15,
		"victories_by_difficulty": [3, 3, 4, 5],
		"classes_won": ["shield", "archer",
			"climber", "bomber", "mage", "healer"],
		"nightmare_nemesis_wins": 2}
	check("legend record tier five control",
		Prestige.tier_of(legend) == 5,
		Prestige.tier_of(legend))
	# Free loot control: first kill of the week
	# still offers the premium choices.
	var loot: Dictionary = NemesisAct5.resolve_kill(
		{"season_week": "2026-W52",
		"nemesis_reward_week": ""})
	check("nemesis win free loot choices",
		bool(loot.get("won", false))
		and not (loot.get("reward_choices",
			[]) as Array).is_empty(),
		loot)
	# Live: clearing Act 4 on Hell records the
	# victory and unlocks Nightmare at once, before
	# Extract or Face Nemesis is even chosen.
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 2
	main._meta.victories = 2
	main._meta.victories_by_difficulty = \
		{"0": 1, "1": 1}
	main._meta.classes_won = []
	main._meta.grant_difficulty_max = 0
	main._reset_run(false)
	main._start_run("shield")
	for i in 600:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
	main.act = 3
	main._endless = false
	main._act_cleared = false
	main._run_over = false
	main._complete_act()
	check("act4 clear unlocks next difficulty",
		int(main._meta.victories_by_difficulty.get(
			"2", 0)) == 1
		and main._meta.difficulty_unlocked(3)
		and "shield" in main._meta.classes_won,
		[main._meta.victories_by_difficulty,
		main._meta.difficulty_unlocked_max,
		main._meta.classes_won])
	# Extract settlement after the Act 4 record
	# never double-counts the victory.
	var victories_after_act4: int = \
		main._meta.victories
	main._panel.visible = false
	main._end_run(true)
	check("extract settlement no double victory",
		main._meta.victories \
			== victories_after_act4,
		[main._meta.victories,
		victories_after_act4])
	# Arena timeout after Act 4: lose settlement
	# stands (round eighty-one), but the Act 4
	# victory and the unlock are already banked.
	main.act = 4
	main.elapsed = 270.0
	main._run_over = false
	main._extracted = false
	main._nemesis_timeout = false
	main._meta.death_return = false
	main._tick_run_loop(0.0)
	check("nemesis timeout keeps act4 unlock",
		main._run_over
		and main._meta.victories \
			== victories_after_act4
		and main._meta.difficulty_unlocked(3)
		and main._meta.death_return,
		[main._run_over, main._meta.victories,
		main._meta.difficulty_unlocked_max,
		main._meta.death_return])
	# Nemesis kill recording: only Nightmare counts
	# toward prestige, and the record carries it.
	if main._meta.has_method("record_nemesis_kill"):
		main._meta.nightmare_nemesis_wins = 0
		main._meta.record_nemesis_kill(2)
		var hell_count: int = \
			main._meta.nightmare_nemesis_wins
		main._meta.record_nemesis_kill(3)
		check("only nightmare nemesis kill counts",
			hell_count == 0
			and main._meta.nightmare_nemesis_wins \
				== 1
			and int(main._meta.prestige_record().get(
				"nightmare_nemesis_wins", 0)) == 1
			and int(main._meta.to_dict().get(
				"nightmare_nemesis_wins", 0)) == 1,
			[hell_count,
			main._meta.nightmare_nemesis_wins])
	else:
		check("only nightmare nemesis kill counts",
			false, "record_nemesis_kill missing")
	main.free()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

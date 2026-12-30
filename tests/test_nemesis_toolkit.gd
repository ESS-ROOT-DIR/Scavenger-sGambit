extends SceneTree
## Nemesis Act 5 P0 pin (diagnostic 2026-12-18): arena build must
## not crash on the fifth terrain profile, the nemesis body is the
## disposition lookup (never rivals[0]), the reward week persists
## on the kill, and the premium claims exactly once then ends the
## run. Repeat-week kills pay the small reward once and end too.
const Toolkit := preload("res://addons/nemesis_toolkit/nemesis_toolkit.gd")
const Meta := preload("res://game/meta.gd")
const Act5 := preload("res://game/nemesis_act5.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)

func _init() -> void:
	# Pure toolkit: profile table covers Act 5, identity is lookup.
	check("terrain profiles cover five acts",
		Act5.TERRAIN_PROFILES.size() == 5
		and Act5.terrain_profile(4).size() == 6
		and Act5.terrain_profile(99) == Act5.terrain_profile(4))
	var state := {
		"Iris": {"disposition": "friendly", "friendship": 800},
		"Mara": {"disposition": "nemesis", "friendship": 0},
		"Vex": {"disposition": "enemy", "friendship": 0},
		"Orin": {"disposition": "enemy", "friendship": 0}}
	check("nemesis lookup by disposition not slot",
		Toolkit.disposition_name(state, "nemesis") == "Mara"
		and Toolkit.body_index(["Iris", "Mara", "Vex"], "Mara") == 1
		and Toolkit.body_index(["Iris", "Mara", "Vex"], "Orin") == 0
		and Toolkit.body_index([], "Mara") == -1)
	var pure = Toolkit.new()
	var reward_fn := func(week: String, rewarded: String) -> Dictionary:
		return Act5.resolve_kill({"season_week": week,
			"nemesis_reward_week": rewarded})
	var reward: Dictionary = pure.begin_reward(
		"season_10", "", reward_fn)
	check("first kill offers premium and names week",
		bool(reward["ok"]) and bool(reward["first"])
		and (reward["reward_choices"] as Array).size() == 3
		and str(reward["reward_week"]) == "season_10")
	check("premium claims exactly once",
		bool(pure.claim_premium("main_ability_upgrade")["ok"])
		and not bool(pure.claim_premium("main_ability_upgrade")["ok"])
		and not pure.premium_pending())
	check("second death same arena resolves nothing",
		not bool(pure.begin_reward(
		"season_10", "season_10", reward_fn)["ok"]))
	var repeat_toolkit = Toolkit.new()
	var repeat: Dictionary = repeat_toolkit.begin_reward(
		"season_10", "season_10", reward_fn)
	check("repeat week small reward no premium",
		bool(repeat["ok"]) and not bool(repeat["first"])
		and (repeat["reward_choices"] as Array).is_empty()
		and int(repeat["repeat_reward"]["shards"]) == 25
		and not repeat_toolkit.premium_pending())

	# Live main: Face from Act 4 builds Act 5 on the right bodies.
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 0
	# Named nemesis is post-prestige; pre-prestige Mirror
	# demotes it. Stage first prestige earned.
	main._meta.victories = 1
	main._meta.victories_by_difficulty = {"3": 1}
	main._meta.classes_won = ["shield"]
	main._meta.nightmare_nemesis_wins = 1
	main._meta.rival_state = state.duplicate(true)
	# Stage the CURRENT week: a hardcoded season_10
	# went stale as the season clock walked past it.
	var live_week: String = main._meta.week_key_now()
	main._meta.season_week = live_week
	main._meta.nemesis_reward_week = ""
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	main.act = 3
	main._open_panel("Nemesis", "nemesis_choice")
	main._face_nemesis()
	check("act5 arena builds without crash",
		main.act == 4 and main._terrain != null
		and not main._panel.visible)
	var nemesis: Node3D = main._rivals[1]
	var ally: Node3D = main._rivals[0]
	check("nemesis body is Mara not rivals0",
		bool(nemesis.get_meta("nemesis_body", false))
		and nemesis.rival_name == "Mara"
		and not bool(ally.get_meta("nemesis_body", false))
		and nemesis.max_health > 70.0, nemesis.max_health)
	check("friendly ally joins player team",
		bool(ally.get_meta("nemesis_ally", false))
		and ally.health_node.team == "player")
	var hp_before: float = nemesis.max_health
	main._face_nemesis()
	check("repeat face refused no rebuild rescale",
		main.act == 4 and is_equal_approx(nemesis.max_health, hp_before))

	# Kill: week persists immediately, premium panel offers choices.
	nemesis.health_node.last_attacker = main._player
	main._on_rival_died(nemesis)
	check("reward week persisted on kill",
		main._meta.nemesis_reward_week == live_week
		and str(main._meta.to_dict()["nemesis_reward_week"]) == live_week
		and main._panel.visible
		and main._panel_id == "nemesis_premium",
		[main._meta.nemesis_reward_week,
		main._meta.week_key_now(),
		main._panel.visible, main._panel_id])
	var restored = Meta.new()
	restored.apply_parsed(main._meta.to_dict())
	check("reward week survives save roundtrip",
		restored.nemesis_reward_week == live_week)
	restored.wipe(4242, false)
	check("new game wipe clears reward week",
		restored.nemesis_reward_week == "")

	# Premium: +0.5 exactly once, panel closes, run ends.
	var mult_before := float(main._meta.main_ability_mult)
	main._apply_nemesis_premium("main_ability_upgrade")
	main._apply_nemesis_premium("main_ability_upgrade")
	main._apply_nemesis_premium("main_ability_upgrade")
	check("premium unbounded click bounded",
		is_equal_approx(float(main._meta.main_ability_mult),
			mult_before + 0.5),
		main._meta.main_ability_mult)
	check("premium claim closes panel ends run",
		main._run_over and main._panel_id != "nemesis_premium")

	print("failures: ", failures)
	quit(1 if failures else 0)

extends SceneTree
## Gold half, act1 clean relics, player five, double synergy
## options, swap/delete, retain one prestige per character,
## weekly one upgrade, levels stats+behavior, death loss.
const MatchLoops := preload("res://game/match_loops.gd")
const RelicSynergy := preload("res://game/relic_synergy.gd")
const MetaScript := preload("res://game/meta.gd")
const GearAffixes := preload("res://game/gear_affixes.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
func _init() -> void:
	# Gold spawns half, floor halved.
	check("gold chance act1 gated half bands",
		MatchLoops.GOLD_CHANCE == [0.0, 0.005, 0.01, 0.02]
		and MatchLoops.gold_chance(0, 0) == 0.0
		and MatchLoops.gold_chance(3, 0) == 0.02)
	check("gold floor half", MatchLoops.GOLD_FLOOR_CHANCE == 0.25)
	# Act 1 start clean: no rival starting relics.
	check("act1 rival start relics none",
		not RelicSynergy.new().has_method("rival_start_count"))
	# Levels: stats and behavior change.
	check("level stats scale",
		RelicSynergy.level_mult(1) == 1.0
		and RelicSynergy.level_mult(3) == 1.5
		and RelicSynergy.level_mult(5) == 2.0)
	var b1: Dictionary = RelicSynergy.behavior("static_core", 1)
	var b3: Dictionary = RelicSynergy.behavior("static_core", 3)
	var b5: Dictionary = RelicSynergy.behavior("static_core", 5)
	check("level behavior changes Lv3 Lv5",
		int(b1["extra_targets"]) == 0 and int(b3["extra_targets"]) == 1
		and int(b5["extra_targets"]) == 2
		and float(b5["proc_mult"]) == 2.0
		and float(b3["radius_mult"]) > 1.0)
	# Meta: one kept per character, weekly one upgrade total.
	var meta: RefCounted = MetaScript.new()
	meta.apply_parsed({"last_class": "shield",
		"class_relics": {"shield": ["blood_pact", "feather_step"],
			"archer": ["dash_nova"]}}, 777)
	check("migration one kept per character",
		str(meta.kept_relic_for("shield")["id"]) == "blood_pact"
		and str(meta.kept_relic_for("archer")["id"]) == "dash_nova")
	meta.retain_relic("shield", "feather_step")
	check("retain replaces, still one",
		str(meta.kept_relic_for("shield")["id"]) == "feather_step"
		and meta.kept_relics_by_class.size() == 2)
	check("weekly upgrade once one class",
		meta.upgrade_kept_relic("shield", "w1") == 2
		and meta.upgrade_kept_relic("archer", "w1") == 0
		and meta.upgrade_kept_relic("archer", "w2") == 2)
	meta.retain_relic("shield", "feather_step")
	check("re-retain same keeps level",
		int(meta.kept_relic_for("shield")["level"]) == 2)
	# Live main.
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.class_relics = {}
	main._meta.drafted_relics = []
	main._meta.kept_relic = {}
	main._meta.kept_relics_by_class = {"shield": {"id": "feather_step", "level": 3}}
	main._meta.relic_upgrade_week = ""
	main._meta.season_week = "w9"
	main._meta.difficulty = 3
	main._meta.victories_by_difficulty = {"0": 1, "1": 1, "2": 1}
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	check("nightmare start level5 player rivals",
		main._level == 5 and main._rivals.all(
			func(r: Node) -> bool: return int(r.get_meta("level", 1)) == 5),
		[main._level, main._rivals.map(
			func(r: Node) -> int: return int(r.get_meta("level", 1)))])
	check("act1 clean kept deferred",
		main._run_relics.is_empty()
		and not main._skill_tree.is_unlocked("feather_step"))
	main._grant_kept_relic()
	check("kept enters act2 counts toward five",
		main._run_relics == ["feather_step"]
		and main._skill_tree.is_unlocked("feather_step"))
	# Feather Step Lv3: 0.12 * 1.5. Atlas passives grant
	# no move speed, so nothing stacks on top.
	check("kept level scales stats live",
		absf(main._effect("move_speed")
			- (0.12 * 1.5)) < 0.001,
		main._effect("move_speed"))
	check("kept level behavior live",
		int(main._relic_behavior("feather_step")["extra_targets"]) == 1)
	check("nightmare act1 rivals zero relics",
		main._rival_relics.size() == 9 and main._rival_relics.all(
			func(ids: Array) -> bool: return ids.is_empty()),
		main._rival_relics)
	main._meta.difficulty = 1
	check("hard start level2", main._start_level() == 2)
	main._meta.difficulty = 2
	check("hell start level3", main._start_level() == 3)
	main._meta.difficulty = 0
	check("normal start level1", main._start_level() == 1)
	main._meta.difficulty = 1
	var hard: Array = main._fresh_rival_relics()
	check("hard act1 rivals zero relics", hard.all(
		func(ids: Array) -> bool: return ids.is_empty()), hard)
	main._meta.difficulty = 2
	check("hell act1 rivals zero relics", main._fresh_rival_relics().all(
		func(ids: Array) -> bool: return ids.is_empty()))
	main._meta.difficulty = 0
	check("normal rivals start 0", main._fresh_rival_relics().all(
		func(ids: Array) -> bool: return ids.is_empty()))
	# Double synergy options: Atlas aligned tag blood.
	var options: Array = main._draw_relic_options()
	check("double options distinct unowned",
		options.size() == 2 and options[0].id != options[1].id
		and options[0].id not in main._run_relics)
	check("first option synergy aligned",
		RelicSynergy.tag_of(options[0].id) == "blood"
		or RelicSynergy.tag_of(options[0].id) == "dash",
		options[0].id)
	# End act screen: name/description/buttons/animation.
	main.act = 0
	main._complete_act()
	check("relic screen animated cards",
		main._panel_id == "relic" and main._relic_cards.size() == 2
		and main._relic_reveal != null)
	var texts: Array = []
	for child in main._panel_box.get_children():
		if child is Button: texts.append(child.text)
	var joined := "\n".join(texts)
	check("screen name description ok delete continue",
		"Delete" in joined and "Continue" in joined
		and str(main._relic_options[0].title) in joined
		and str(main._relic_options[0].description) in joined, texts)
	main._relic_reveal.tick(10.0)
	var before: int = main._run_relics.size()
	var first_pick: Resource = main._relic_options[0]
	main._choose_relic_option(0)
	if main._panel_id == "relic_affix":
		var ids: Array = GearAffixes.roll_affix_options(
			main._rng, "green", 1)
		main._pick_relic_affix(first_pick, str(ids[0]))
	check("ok take then countdown hotload",
		main._run_relics.size() == before + 1
		and main._panel_id == "loading" and main._transition_stage >= 0,
		[main._run_relics, main._panel_id])
	finish_transition(main)
	check("hotloaded next act cleanup", main.act == 1 and main._revealed)
	# Fill to five, swap any, delete path.
	for id in ["blood_pact", "dash_nova", "static_core", "auto_nova"]:
		if main._run_relics.size() < 5:
			main._grant_relic(main._relics_by_id()[id])
	check("five total cap",
		main._run_relics.size() == 5
		and not main._grant_relic(main._relics_by_id()["gravity_vortex"]))
	main._show_relic_screen(func() -> void: pass)
	main._relic_reveal.tick(10.0)
	var new_id: String = main._relic_options[0].id
	var swap_pick: Resource = main._relic_options[0]
	main._choose_relic_option(0)
	if main._panel_id == "relic_affix":
		var ids2: Array = GearAffixes.roll_affix_options(
			main._rng, "green", 1)
		main._pick_relic_affix(swap_pick, str(ids2[0]))
	check("full opens swap any", main._panel_id == "relic_swap",
		main._panel_id)
	var old_id: String = main._run_relics[1]
	main._swap_relic(old_id, new_id)
	check("swap any keeps five",
		main._run_relics.size() == 5 and new_id in main._run_relics
		and old_id not in main._run_relics, main._run_relics)
	# Death: earned relics kept, period.
	main._end_run(false)
	check("death keeps earned relics",
		main._run_relics.size() == 5
		and "feather_step" in main._meta.relics_for_class("shield"),
		main._run_relics)
	# Act4 victory retain choose one, saved, weekly upgrade.
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	main._grant_kept_relic()
	for id in ["blood_pact", "dash_nova", "static_core"]:
		main._grant_relic(main._relics_by_id()[id])
	main.act = 3
	main._complete_act()
	check("act4 relic screen first", main._panel_id == "relic")
	main._relic_reveal.tick(10.0)
	var draft_pick: Resource = main._relic_options[0]
	main._choose_relic_option(0)
	# Green draft rolls open the affix pick before grant.
	if main._panel_id == "relic_affix":
		var affix_ids: Array = GearAffixes.roll_affix_options(
			main._rng, "green", 1)
		main._pick_relic_affix(draft_pick, str(affix_ids[0]))
	if main._panel_id == "relic_swap":
		main._swap_relic(str(main._run_relics[0]),
			str(draft_pick.id))
	# Gambit first, then Extract or Face Nemesis, then retain.
	check("act4 gambit screen after draft",
		main._panel_id == "gambit_relic", main._panel_id)
	main._show_nemesis_offer()
	main._extract_run()
	check("act4 retain screen five choose",
		main._panel_id == "relic_retain" and main._run_relics.size() == 5,
		[main._panel_id, main._run_relics])
	main._retain_choice("blood_pact")
	check("retain one saved immediately",
		str(main._meta.kept_relic_for("shield")["id"]) == "blood_pact"
		and main._panel_id == "relic_upgrade")
	var lvl: int = main._meta.upgrade_kept_relic("shield", "w9")
	check("weekly upgrade from retain", lvl == 2
		and main._meta.upgrade_kept_relic("archer", "w9") == 0)
	main._end_run(true)
	main._end_run(false)
	check("victory saved death keeps retained",
		str(main._meta.kept_relic_for("shield")["id"]) == "blood_pact")
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

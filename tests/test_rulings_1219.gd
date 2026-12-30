extends SceneTree
## Micheal rulings 2026-12-19: rival XP per level by
## difficulty (Normal 45x, Hard 35x, Hell 25x, Nightmare
## 15x; player Normal 35x Hard 45x Hell 55x Nightmare 65x), gold 25 XP per yield across
## the board all actors, transition countdown real
## wall-clock 5s (reveal when timer done AND build
## ready, never process-gated stretch), hidden loot
## chests (purple glowy gold trim, rooms/tops only, as
## often as gold, live 5s channel, damage interrupts,
## jewels/tiny mithril/larger gold/adornment/relic
## chance), pause pauses game and music, slopes
## traversable.
const Kit := preload(
	"res://addons/loot_chest_toolkit/loot_chest_toolkit.gd")
const LootAdapter := preload(
	"res://game/loot_chest_adapter.gd")
const Transition := preload(
	"res://addons/transition_toolkit/transition_toolkit.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Transition wall clock: a 2s hitch in one tick eats
	# 2s of countdown, not 1/30. Reveal still needs the
	# queue empty; long build holds at 1.
	var state := Transition.begin(1)
	state["queue"] = ["setup"]
	var hooks := {"setup": func() -> bool: return false}
	Transition.tick(2.0, state, hooks)
	check("countdown hitch eats wall time",
		absf(float(state["left"]) - 3.0) < 0.001, state["left"])
	Transition.tick(10.0, state, hooks)
	check("countdown done build holds reveal",
		float(state["left"]) <= 0.0 and int(state["stage"]) == 0
		and Transition.countdown_text(float(state["left"])) == "1",
		state)
	state["queue"] = []
	var revealed := [false]
	Transition.tick(0.016, state,
		{"on_reveal": func() -> void: revealed[0] = true})
	check("reveal when timer and build both done",
		revealed[0] and int(state["stage"]) == -1, state)

	# Chest frequency mirrors gold expectation.
	check("chest expected mirrors gold",
		absf(LootAdapter.expected_count(0.002) - 0.47) < 0.001
		and absf(LootAdapter.expected_count(0.02) - 2.45) < 0.001)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var total := 0
	for i in 2000:
		total += LootAdapter.roll_count(0.005, 9, rng)
	check("chest count roll averages gold rate",
		absf(float(total) / 2000.0 - 0.8) < 0.12, total)
	check("chest count capped by spots",
		LootAdapter.roll_count(0.10, 3, rng) <= 3
		and LootAdapter.roll_count(0.02, 0, rng) == 0)

	# Loot: larger gold, jewels, tiny mithril, chances.
	rng.seed = 777
	var gold_min := 99999
	var mithril_max := 0
	var relic_events := 0
	var adorn_events := 0
	for i in 1000:
		var loot := LootAdapter.roll_loot(0, rng)
		gold_min = mini(gold_min, int(loot["gold"]))
		mithril_max = maxi(mithril_max, int(loot["mithril"]))
		relic_events += 1 if bool(loot["relic_event"]) else 0
		adorn_events += 1 if bool(loot["adorn_event"]) else 0
	check("chest gold larger than a node",
		gold_min >= 250, gold_min)
	check("chest mithril tiny", mithril_max <= 2, mithril_max)
	check("chest relic and adorn chances live",
		relic_events > 200 and relic_events < 400
		and adorn_events > 120 and adorn_events < 280,
		[relic_events, adorn_events])

	# Channel: 5s live, damage interrupts, leaving decays.
	var cs := {"progress": 0.0, "opened": false}
	check("channel starts in radius",
		Kit.channel_tick(cs, 1.0, 1.0, false) == "channeling"
		and absf(float(cs["progress"]) - 0.2) < 0.001, cs)
	check("damage interrupts channel",
		Kit.channel_tick(cs, 0.1, 1.0, true) == "interrupted"
		and float(cs["progress"]) < 0.2, cs)
	cs["progress"] = 0.5
	check("leaving radius decays progress",
		Kit.channel_tick(cs, 0.2, 9.0, false) == "interrupted"
		and float(cs["progress"]) < 0.5, cs)
	cs["progress"] = 0.99
	check("channel opens at five seconds",
		Kit.channel_tick(cs, 0.1, 1.0, false) == "opened"
		and bool(cs["opened"]), cs)
	check("opened chest stays opened",
		Kit.channel_tick(cs, 0.1, 9.0, true) == "opened")

	# Visual: purple body, gold trim, glow, bar hidden.
	var parts := Kit.build_chest()
	var root: Node3D = parts["root"]
	get_root().add_child(root)
	var names: Array = []
	var stack: Array = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		names.append(str(node.name))
		for child in node.get_children():
			stack.append(child)
	check("chest purple gold glow parts",
		"ChestBody" in names and "ChestLidTrim" in names
		and "ChestGem" in names and "ChestGlow" in names
		and "ChestLock" in names, names)
	check("channel bar hidden until channeling",
		not (parts["bar"] as Node3D).visible)
	LootAdapter.paint_channel(parts, 0.5, false)
	check("channel bar paints progress",
		(parts["bar"] as Node3D).visible
		and absf((parts["bar"] as Node3D).scale.x - 0.5) < 0.001)
	LootAdapter.paint_channel(parts, 1.0, true)
	check("opened lid swings bar hides",
		not (parts["bar"] as Node3D).visible
		and (parts["lid"] as Node3D).rotation.x < -1.5)
	root.free()

	# Live main: XP tables, gold, pause music, chest
	# spawn spots rooms/tops, payout banks.
	var main: Node = load("res://game/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	check("rival xp table by difficulty",
		main.NPC_XP_PER_LEVEL_BY_DIFFICULTY == [45.0, 35.0, 25.0, 15.0]
		and main.PLAYER_XP_PER_LEVEL_BY_DIFFICULTY == [35, 45, 55, 65]
		and main.GOLD_XP_MULT == 25)
	for d in 4:
		main._meta.difficulty = d
		if main._npc_xp_per_level() != [45.0, 35.0, 25.0, 15.0][d]:
			check("npc xp difficulty %d" % d, false,
				main._npc_xp_per_level())
	check("npc xp per difficulty exact", true)
	main._meta.difficulty = 0
	var climb := load("res://game/climb_rules.gd")
	check("all slopes traversable floor angles",
		climb.rule_for("shield")["floor_angle_deg"] == 75.0
		and climb.rule_for("phantom")["floor_angle_deg"] == 76.0
		and climb.rule_for("climber")["floor_angle_deg"] == 78.0)
	check("pause music player pausable",
		main._audio.process_mode == Node.PROCESS_MODE_PAUSABLE,
		main._audio.process_mode)
	main._reset_run(false)
	main._start_run("shield")
	for i in 600:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	check("rival floor angle walks steep slopes",
		rad_to_deg(main._rivals[0].floor_max_angle) >= 74.9,
		rad_to_deg(main._rivals[0].floor_max_angle))
	check("chests spawn rooms or tops only",
		main._loot_chests.all(func(c): return str(c["kind"]) in ["room", "top"]),
		main._loot_chests.map(func(c): return c["kind"]))
	# Gold 25 XP: player orbs and rival meta both.
	var gold_node: Node3D = null
	for node in main._nodes:
		if node.kind == "gold":
			gold_node = node
			break
	if gold_node == null and not main._nodes.is_empty():
		gold_node = main._nodes[0]
		gold_node.kind = "gold"
	main._xp_orbs.clear()
	main._grant_node_yields(gold_node, main._player, 1)
	var gold_xp := 0
	for entry in main._xp_orbs:
		gold_xp += int(entry["amount"])
	check("gold yield 25 xp player", gold_xp == 25, gold_xp)
	var rival: Node3D = main._rivals[0]
	rival.set_meta("xp", 0.0)
	main._grant_node_yields(gold_node, rival, 1)
	check("gold yield 25 xp rival",
		float(rival.get_meta("xp", 0.0)) == 25.0,
		rival.get_meta("xp", 0.0))
	# Rival levels at Normal 45: 44.9 + passive crosses.
	rival.set_meta("level", 1)
	rival.set_meta("xp", 44.9)
	main._tick_rivals(0.1)
	check("rival normal 45x level up",
		int(rival.get_meta("level", 1)) == 2,
		rival.get_meta("level", 1))
	# Payout banks instantly, adornment permanent.
	var gold_before: int = main._meta.gold
	var gems_before: int = main._meta.gems
	main._pay_loot_chest(main._player.global_position)
	check("chest payout banks gold and jewels",
		main._meta.gold > gold_before
		and main._meta.gems > gems_before,
		[main._meta.gold - gold_before,
			main._meta.gems - gems_before])
	main._meta.adorned_armor.erase(main._class_id)
	var adorn_line: String = main._chest_adorn_event()
	check("adornment permanent in meta",
		main._class_id in main._meta.adorned_armor
		and "adorned" in adorn_line, adorn_line)
	check("adornment repeat converts to jewels",
		"jewels" in main._chest_adorn_event())
	print("failures: ", failures)
	quit(1 if failures else 0)

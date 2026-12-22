extends SceneTree
## Round ninety-three: kill credit is the last hit,
## DoT included. Rivals level and farm their own:
## animal and rival kills pay the killer XP, shards,
## loot, and relic procs; neutral assists earn
## reputation; Endless and nemesis rewards pay only
## the credited killer. Indirect player damage
## (summon, charmed beast, shrine turret) credits
## the owner, never the creature body.
var failures := 0
func check(n: String, ok: bool, d: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + n
		+ ("" if ok else " " + str(d)))
	if not ok: failures += 1

func _init() -> void:
	await process_frame
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 3
	main.run_seed = 9393
	main._reset_run(false)
	main._transition_stage = -1
	main.build_act(1)
	main._started = true
	main._panel.visible = false
	main._panel_id = ""
	main._revealed = false
	main._reveal_act()
	paused = false
	var a: Node = main._rivals[0]
	var b: Node = main._rivals[1]
	var c: Node = main._rivals[2]

	# DoT: no player stack, the last damaging
	# application takes the tick kill, not the
	# largest earlier share.
	var se: Node = load(
		"res://addons/status_effects/status_effects.gd").new()
	c.add_child(se)
	se.apply_stack("bleed", 9.0, 5.0, a, 5, false,
		"rival:a")
	se.apply_stack("bleed", 1.0, 5.0, b, 5, false,
		"rival:b")
	check("dot last application credited",
		se.credit_source("bleed") == b,
		se.credit_source("bleed"))
	se.queue_free()

	# Rival kills rival: killer banks XP, own shards,
	# half the bag, and Crimson Aegis; player gets
	# no kill, XP, shards, or loot.
	var ai: int = main._rivals.find(a)
	main._rival_relics[ai] = ["crimson_aegis"]
	a.set_meta("xp", 0.0)
	a.health_node.health = a.health_node.max_health - 20.0
	var a_entry: Dictionary = main._rival_entry(
		main._rival_name_of(a))
	var a_shards := int(a_entry.get("shards_banked", 0))
	b.bag.counts.clear()
	b.bag.items.clear()
	b.bag.add(main._items["wood"], 6)
	var player_wood: int = main._bag.count("wood")
	var a_wood: int = a.bag.count("wood")
	var player_shards: int = main._meta.shards
	var player_kills: int = main._stats["kills"]
	b.health_node.last_attacker = a
	b.health_node.health = 0.0
	main._on_rival_died(b)
	check("rival rival-kill xp and shards own",
		float(a.get_meta("xp", 0.0)) >= 25.0
		and int(a_entry.get("shards_banked", 0))
			== a_shards + 5
		and int(a_entry.get("shards_earned", 0)) >= 5,
		[a.get_meta("xp", 0.0), a_entry])
	check("rival rival-kill loot half own",
		a.bag.count("wood") == a_wood + 3
		and b.bag.count("wood") == 0
		and main._bag.count("wood") == player_wood,
		[a.bag.count("wood"), b.bag.count("wood"),
			main._bag.count("wood")])
	check("rival rival-kill relic proc own",
		a.health_node.bubble_pool("crimson_aegis") > 0.0,
		a.health_node.bubble_pool("crimson_aegis"))
	check("rival kill pays player nothing",
		main._meta.shards == player_shards
		and main._stats["kills"] == player_kills,
		[main._meta.shards, main._stats["kills"]])

	# Rival kills animal: XP, shards, meat loot to
	# the killer bag; player bag untouched.
	var creature: Node = null
	for cr in main._creatures:
		if cr.alive and cr.kind == "rabbit":
			creature = cr
			break
	var a_xp := float(a.get_meta("xp", 0.0))
	var a_meat: int = a.bag.count("meat")
	var player_meat: int = main._bag.count("meat")
	creature.health_node.last_attacker = a
	creature.health_node.health = 0.0
	main._on_creature_died(creature)
	check("rival animal-kill xp shards loot own",
		float(a.get_meta("xp", 0.0)) >= a_xp + 12.0
		and int(a_entry.get("shards_banked", 0))
			== a_shards + 7
		and a.bag.count("meat") > a_meat
		and main._bag.count("meat") == player_meat,
		[a.get_meta("xp", 0.0), a_entry,
			a.bag.count("meat"), main._bag.count("meat")])

	# Rival farming levels the rival like the player:
	# a tree yield pays XP into the rival curve.
	var node: Node = null
	for n in main._nodes:
		if n.kind == "tree":
			node = n
			break
	a_xp = float(a.get_meta("xp", 0.0))
	main._grant_node_yields(node, a, 3)
	check("rival farm yield xp own",
		float(a.get_meta("xp", 0.0)) >= a_xp + 3.0,
		[a_xp, a.get_meta("xp", 0.0)])

	# Indirect player damage credits the owner:
	# summon, charmed beast, and Endless turret kills
	# are player kills. Endless secret nemesis pays
	# its shards and gems on the turret kill.
	main._endless = true
	var kills0: int = main._stats["kills"]
	var shards0: int = main._meta.shards
	var gems0: int = main._meta.gems
	var proxy: Node = main._creatures[0]
	proxy.set_meta("summoned", true)
	proxy.set_meta("summon_owner", main._player)
	c.set_meta("endless_nemesis", true)
	c.health_node.last_attacker = proxy
	c.health_node.health = 0.0
	main._on_rival_died(c)
	check("summon kill credits owner endless pays",
		main._stats["kills"] == kills0 + 1
		and main._meta.shards > shards0 + 20
		and main._meta.gems == gems0 + 5,
		[main._stats["kills"], main._meta.shards,
			main._meta.gems])
	main._endless = false

	# Neutral assist: a neutral rival killing an
	# enemy rival earns reputation toward the player.
	var neutral: Node = main._rivals[3]
	var enemy: Node = main._rivals[4]
	var n_entry: Dictionary = main._rival_entry(
		main._rival_name_of(neutral))
	var e_entry: Dictionary = main._rival_entry(
		main._rival_name_of(enemy))
	n_entry["disposition"] = "neutral"
	n_entry["neutral_rep"] = 0.0
	e_entry["disposition"] = "enemy"
	enemy.health_node.last_attacker = neutral
	enemy.health_node.health = 0.0
	main._on_rival_died(enemy)
	check("neutral assist reputation",
		float(n_entry.get("neutral_rep", 0.0)) > 0.0,
		n_entry)

	# Nemesis arena: a non-player kill pays no
	# prestige, no reward week, no premium panel;
	# the run still settles, Act Four already banked.
	main.act = 4
	main._run_over = false
	var nemesis: Node = main._rivals[5]
	nemesis.set_meta("nemesis_body", true)
	var wins0: int = main._meta.nightmare_nemesis_wins
	var week0: String = main._meta.nemesis_reward_week
	nemesis.health_node.last_attacker = a
	nemesis.health_node.health = 0.0
	main._on_rival_died(nemesis)
	check("nemesis nonplayer kill no prestige loot",
		main._meta.nightmare_nemesis_wins == wins0
		and main._meta.nemesis_reward_week == week0
		and main._panel_id != "nemesis_premium",
		[main._meta.nightmare_nemesis_wins,
			main._meta.nemesis_reward_week,
			main._panel_id])
	check("nemesis nonplayer kill settles run",
		main._run_over, main._run_over)
	main.free()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

extends SceneTree
## Micheal 2026-12-18: bleed death player applied counts
## player kill loot XP. Death and Act 4 victory scoreboard:
## rival damage, player healed, player damage, each rival
## kill, total healing, separated per act.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func panel_text(main: Node) -> String:
	var bits: Array[String] = []
	var stack: Array = [main._panel_box]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is Label:
			bits.append(node.text)
		if node is Button:
			bits.append(node.text)
		for child in node.get_children():
			stack.append(child)
	return "\n".join(bits)

func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._start_run("shield")
	main._transition_stage = -1
	main.build_act(0)
	await physics_frame
	main._transition_stage = -1
	main._started = true
	main._revealed = true
	main.act = 0
	var rival: Node3D = main._rivals[0]
	var other_rival: Node3D = main._rivals[1]
	rival.global_position = main._player.global_position + Vector3(3, 0, 0)
	other_rival.global_position = main._player.global_position + Vector3(-3, 0, 0)

	# Rival damage to player records per act and per rival.
	main._player_health.health = 80.0
	main._max_health = 100.0
	main._player_health.max_health = 100.0
	main._player_health.shield = 0.0
	main._player_health.shield_max = 0.0
	main._player_health.take_hit({"damage": 10.0, "kind": "blunt",
		"mode": "melee", "team": "enemy", "from": rival})
	var act1: Dictionary = main._scoreboard["Act 1"]
	check("rival damage recorded act1",
		float(act1["rival_damage"]) > 0.0, act1)
	check("rival damage per rival",
		float(act1["rivals"][str(rival.get_meta("archetype"))]["taken"]) > 0.0, act1)

	# Healing counts actual HP restored, overheal excluded.
	var hp_before: float = main._player_health.health
	var healed: float = main._heal_player(1000.0)
	check("healing actual only", healed > 0.0
		and is_equal_approx(main._player_health.health, 100.0)
		and is_equal_approx(float(act1["healing"]), healed),
		[hp_before, healed, act1])

	# Player damage to rival records; bleed applied by player,
	# then a rival bleed stack lands later. Bleed death still
	# credits player: kill, XP, shards, rival bag loot.
	rival.bag.counts.clear()
	rival.bag.items.clear()
	rival.bag.add(main._items["wood"], 4)
	var xp_before := 0
	for orb in main._xp_orbs:
		xp_before += int(orb["amount"])
	var shards_before: int = main._meta.shards
	var wood_before: int = main._bag.count("wood")
	var kills_before: int = main._stats["kills"]
	rival.health_node.health = 3.0
	rival.health_node.max_health = 100.0
	# Weekly friend rival rides team player; bleed needs
	# a hostile defender, stage the enemy team.
	rival.health_node.team = "rival"
	rival.health_node.dodge_chance = 0.0
	rival.health_node.deflect_projectile_chance = 0.0
	rival.health_node.invulnerable = false
	rival.health_node.shield = 0.0
	var sword: Resource = load("res://data/weapons/sword.tres") \
		if ResourceLoader.exists("res://data/weapons/sword.tres") \
		else load("res://data/weapons/wooden_sword.tres")
	rival.health_node.take_hit({"damage": 1.0, "kind": "slash",
		"mode": "melee", "team": "player", "from": main._player,
		"weapon": sword})
	var se: Node = rival.get_node_or_null("StatusEffects")
	check("player bleed applied", se != null
		and int(se.stacks.get("bleed", 0)) >= 1)
	se.apply_stack("bleed", 5.0, 5.0, other_rival, 5, false, "enemy")
	check("mixed bleed stacks tracked",
		int(se.stacks["bleed"]) == 2, se.stacks)
	check("credit source is player", se.credit_source("bleed") == main._player)
	rival.health_node.health = 0.5
	for i in 120:
		await process_frame
		if main._stats["kills"] > kills_before:
			break
	check("bleed death counts player kill",
		main._stats["kills"] == kills_before + 1, main._stats)
	var xp_after := int(main._xp)
	for orb in main._xp_orbs:
		xp_after += int(orb["amount"])
	check("bleed death XP paid", xp_after > xp_before,
		[xp_before, xp_after])
	check("bleed death shards paid", main._meta.shards > shards_before,
		[shards_before, main._meta.shards])
	check("bleed death loot paid", main._bag.count("wood") > wood_before,
		[wood_before, main._bag.count("wood")])
	check("scoreboard rival kill act1",
		int(act1["rival_kills"]) == 1
		and int(act1["rivals"][str(rival.get_meta("archetype"))]["kills"]) == 1, act1)
	check("scoreboard player damage includes bleed",
		float(act1["player_damage"]) > 1.0, act1)
	# Died emits once: no duplicate loot on later frames.
	var kills_after: int = main._stats["kills"]
	for i in 30:
		await process_frame
	check("bleed death credited once",
		main._stats["kills"] == kills_after, main._stats)

	# Act separation: Act 2 rows do not touch Act 1.
	main.act = 1
	main._player_health.health = 50.0
	main._heal_player(10.0)
	main._score_damage(7.0, {"from": other_rival}, main._player)
	main._score_damage(9.0, {"from": main._player}, other_rival)
	var act2: Dictionary = main._scoreboard["Act 2"]
	check("act2 separated", float(act2["healing"]) == 10.0
		and float(act2["rival_damage"]) == 7.0
		and float(act2["player_damage"]) == 9.0
		and float(act1["healing"]) == healed, [act1, act2])
	var totals: Dictionary = main._scoreboard_totals()
	check("totals sum acts",
		is_equal_approx(float(totals["healing"]), healed + 10.0)
		and int(totals["rival_kills"]) == 1, totals)

	# Death scoreboard panel, no instant scene change.
	main.act = 1
	main._run_over = false
	main._player_dying = true
	main._end_run(false)
	await process_frame
	var death_text := panel_text(main)
	check("death scoreboard shown", main._panel.visible
		and main._panel_id == "summary"
		and "Death." in death_text and "SCOREBOARD" in death_text,
		death_text.left(300))
	check("death scoreboard per act rows",
		"Act 1" in death_text and "Act 2" in death_text
		and "TOTAL" in death_text and "Healing" in death_text
		and rival.rival_name in death_text, death_text.left(600))

	# Act 4 victory scoreboard.
	main.act = 3
	main._score_damage(11.0, {"from": rival}, main._player)
	main._score_damage(13.0, {"from": main._player}, rival)
	main._run_over = false
	main._player_dying = false
	main._extracted = false
	main._end_run(true)
	await process_frame
	var victory_text := panel_text(main)
	check("act4 victory scoreboard shown", main._panel.visible
		and "Victory." in victory_text and "SCOREBOARD" in victory_text
		and "Act 4" in victory_text and "TOTAL" in victory_text,
		victory_text.left(600))
	print("FAILURES ", failures)
	quit(1 if failures else 0)

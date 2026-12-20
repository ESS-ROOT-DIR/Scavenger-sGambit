extends SceneTree
## Micheal: normal dash/jump levels 1-2 all classes player+NPC,
## class dash level 3, class jump level 5, icons swap, no gate
## text; player XP Normal 35x, rival XP by difficulty (Normal
## 45x); rivals get the buyable
## supply cache Acts 2-4 regardless of player purchase; mithril
## actually spawns visible Acts 2-4 beside heartwood.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._meta.unlocks.erase("supply_cache")
	main._start_run("archer")
	finish_transition(main)
	# Level 1: normal dash/jump, generic icons, nothing locked.
	check("lvl1 normal dash traits", not main._player.dash_reverse and main._player.dash_cooldown_mult == 3.0, main._player.dash_cooldown_mult)
	check("lvl1 generic dash icon, trap icon archer, unlocked buttons", not main._touch.dash_class_unlocked and main._touch.jump_class_unlocked and not bool(main._touch.locked.get("dash", true)) and not bool(main._touch.locked.get("jump", true)))
	main._player._dash_cooldown = 0.0
	main._on_dash()
	check("lvl1 normal dash fires 3s cd", main._player.is_dashing() and is_equal_approx(main._player._dash_cooldown, 3.0), main._player._dash_cooldown)
	main._player.velocity.y = 0.0
	main._player._air_jumps_left = 1
	main._on_jump()
	check("lvl1 archer no jump, rope trap fires CD20", main._player.velocity.y <= 4.0 and main._trap_cooldown == 20.0, [main._player.velocity.y, main._trap_cooldown])
	# Player XP Normal 35x exact.
	main._meta.difficulty = 0
	main._collect_xp(34)
	check("xp 34 no level", main._level == 1)
	main._collect_xp(1)
	check("xp 35 level 2", main._level == 2 and main._xp == 0, [main._level, main._xp])
	main._collect_xp(70)
	check("level 3 class dash unlocks", main._level == 3 and main._player.dash_reverse and main._player.dash_cooldown_mult == 8.0 and main._touch.dash_class_unlocked, [main._level, main._player.dash_cooldown_mult])
	check("level 3 archer trap icon stays, no jump traits", main._touch.jump_class_unlocked and main._player.float_mult == 0.25)
	main._collect_xp(105 + 140)
	check("level 5 class jump unlocks", main._level == 5 and main._touch.jump_class_unlocked and main._player.float_mult == 0.12, [main._level, main._player.float_mult])
	# NPC gates + rival XP Normal 45x (2026-12-19).
	var climber: Node3D = main._rivals[0]
	var archer: Node3D = main._rivals[1]
	main._apply_rival_mobility(climber, "climber", 1)
	check("npc lvl1 normal dash jump", climber.dash_cooldown == 3.0 and climber.auto_dash_cooldown == 3.0 and climber.abilities.can_jump and not climber.abilities.can_climb)
	main._apply_rival_mobility(climber, "climber", 5)
	check("npc lvl5 class jump climb", climber.abilities.can_climb and climber.dash_cooldown == 10.0)
	main._apply_rival_mobility(archer, "archer", 2)
	check("npc archer lvl2 no jump ever dash3", not archer.abilities.can_jump and archer.dash_cooldown == 3.0)
	main._apply_rival_mobility(archer, "archer", 5)
	check("npc archer lvl5 class dash8 no plain jump", archer.dash_cooldown == 8.0 and not archer.abilities.can_jump)
	climber.set_meta("level", 1)
	main._meta.difficulty = 0
	climber.set_meta("xp", 44.9)
	main._tick_rivals(0.1)
	check("npc xp normal 45x level up", int(climber.get_meta("level", 1)) == 2, climber.get_meta("level", 1))
	# Rival supply cache Acts 2-4, player never bought it.
	check("player did not buy cache", not main._meta.has_unlock("supply_cache"))
	for rival in main._rivals:
		rival.bag.counts.clear()
		rival.bag.items.clear()
	main.build_act(1)
	var cache_ok := true
	for rival in main._rivals:
		cache_ok = cache_ok and rival.bag.count("wood") == 7 and rival.bag.count("herb") == 6 and rival.bag.count("stone") == 4 and rival.bag.count("meat") == 1
	check("act2 all rivals supply cache", cache_ok, main._rivals[0].bag.counts)
	main.build_act(1)
	check("act2 rebuild no double cache", main._rivals[0].bag.count("wood") == 7, main._rivals[0].bag.counts)
	# Mithril + heartwood present and mithril visible, Acts 2-4.
	for act_i in [1, 2, 3]:
		if act_i > 1:
			main.build_act(act_i)
		var mithril: Array = main._nodes.filter(func(n: Node) -> bool: return n.has_meta("mithril"))
		var heartwood: Array = main._nodes.filter(func(n: Node) -> bool: return n.has_meta("heartwood"))
		var crystals := 0
		if not mithril.is_empty():
			for child in mithril[0].get_children():
				if "mithril_crystal" in child.name and child.visible:
					crystals += 1
		var crystal: bool = crystals == 7 and not mithril.is_empty() \
			and str(mithril[0].item.title).to_lower().contains("mithril")
		check("act%d mithril spawns visible" % (act_i + 1), not mithril.is_empty() and crystal, [mithril.size(), crystals])
		check("act%d heartwood spawns" % (act_i + 1), not heartwood.is_empty(), heartwood.size())
	check("act3 rivals cache again", main._rivals[0].bag.count("wood") >= 14, main._rivals[0].bag.counts)
	var wood_before: int = main._rivals[0].bag.count("wood")
	main.build_act(0)
	check("act1 no rival cache", main._rivals[0].bag.count("wood") == wood_before, main._rivals[0].bag.counts)
	var src := FileAccess.get_file_as_string("res://game/main.gd")
	check("no gate text popups", not src.contains("DASH LV3") and not src.contains("JUMP LV5"))
	# Bag: proper names collected only, never zero clutter.
	main._bag.counts.clear()
	main._bag.items.clear()
	main._bag.add(main._items["wood"], 3)
	main._bag.add(main._items["ironwood"], 2)
	main._bag.add(main._items["heartwood"], 1)
	main._bag.add(main._items["mithril"], 1)
	main._bag.add(main._items["herb"], 5)
	main._meta.seed_stock = {"herb": 1, "shadow_cap": 2, "frost_mint": 0}
	main._meta.bait_stock = {}
	main._meta.fertilizer = 0
	var lines: Array = main._bag_lines()
	check("bag materials this run only", lines == ["Pine Wood x3", "Ironwood x2", "Heartwood x1", "Mithril x1", "Grasses x5"], lines)
	main._panel.visible = false
	main._toggle_bag_panel()
	var texts: Array[String] = []
	for child in main._panel_box.get_children():
		if "text" in child:
			texts.append(str(child.text))
	var joined := "\n".join(texts)
	check("bag panel no zero or seed clutter", not joined.contains("x0") and not joined.contains("Stone") and joined.contains("Pine Wood x3") and not joined.contains("Seed"), joined)
	var farm = load("res://game/farm.gd").new()
	farm.meta.farm_herbs = 4
	farm.meta.crop_stock = {"shadow_cap": 2, "frost_mint": 0}
	farm.meta.fish_stock = {"ember_koi": 1, "eel": 0}
	farm.meta.bait_stock = {"worm": 3, "glow_grub": 0}
	farm.meta.meals = 0
	farm.meta.potions = 1
	farm.meta.fertilizer = 0
	var farm_lines: Array = farm._farm_bag_lines()
	check("farm bag proper names no zero", farm_lines == ["Grasses x4", "Shadow Cap x2", "Ember Koi x1", "Worm Bait x3", "Battle Elixirs x1"], farm_lines)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

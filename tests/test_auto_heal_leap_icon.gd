extends SceneTree
## Micheal: Atlas jump icon is heroic leap art, not shield
## bash. Auto-healing order law 2026-12-18: bandages always
## checked first, cooked meat always second. Fixes the
## not-healing loop where meat HoT blocked bandages.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
func set_hp(main: Node, frac: float) -> void:
	main._player_health.health = main._max_health * frac
	main._health = main._player_health.health
	main._consumable_ready_at = 0
	main._meat_hot_left = 0.0
	if main._panel: main._panel.visible = false
func _init() -> void:
	var Heal := load("res://game/heal_rules.gd")
	# Pure decision table, exact.
	check("full hp no heal", Heal.auto_heal_choice(1.0, 3, 2, false) == "")
	check("90pct no waste", Heal.auto_heal_choice(0.90, 3, 2, false) == "")
	check("80pct bandage", Heal.auto_heal_choice(0.80, 3, 2, false) == "bandage")
	check("70pct bandage not meat", Heal.auto_heal_choice(0.70, 3, 2, false) == "bandage")
	check("60pct bandage first", Heal.auto_heal_choice(0.60, 3, 2, false) == "bandage")
	check("60pct meat second no bandage", Heal.auto_heal_choice(0.60, 0, 2, false) == "cooked_meat")
	check("40pct bandage first", Heal.auto_heal_choice(0.40, 3, 2, false) == "bandage")
	check("60pct bandage when no meat", Heal.auto_heal_choice(0.60, 3, 0, false) == "bandage")
	check("75pct lone meat waits", Heal.auto_heal_choice(0.75, 0, 2, false) == "")
	check("hot ticking bandage still first", Heal.auto_heal_choice(0.60, 3, 2, true) == "bandage")
	check("hot ticking no meat re-eat", Heal.auto_heal_choice(0.60, 0, 2, true) == "")
	check("hot emergency bandage", Heal.auto_heal_choice(0.30, 3, 2, true) == "bandage")
	check("craft bandage hurt empty", Heal.auto_heal_craft(0.60, 0, 0, 3, 0, 0, false) == "bandage")
	check("craft meat no grasses", Heal.auto_heal_craft(0.60, 0, 0, 0, 1, 1, false) == "cooked_meat")
	check("no survival craft scratch", Heal.auto_heal_craft(0.80, 0, 0, 9, 1, 1, false) == "")
	# Icon art exists, round, transparent corners, not shield.
	var leap: Texture2D = load("res://assets/icons/jump_shield.png")
	var shield: Texture2D = load("res://assets/icons/skill_shield.png")
	var img := leap.get_image()
	check("leap icon 512 transparent corner", leap.get_width() == 512 and img.get_pixel(0, 0).a == 0.0, leap.get_size())
	check("leap icon not shield bash art", leap.resource_path != shield.resource_path)
	var tc: Control = load("res://game/touch_controls.gd").new()
	tc.skill_class = "shield"
	tc.jump_class_unlocked = true
	check("shield jump wired leap icon",
		tc.icon_for("jump").resource_path.ends_with(
			"jump_shield.png"),
		tc.icon_for("jump").resource_path)
	tc.free()
	# Real scene behavior.
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	check("atlas revealed", main._revealed and main._class_id == "shield")
	# Stock known items.
	main._bag.counts.clear()
	main._bag.items.clear()
	main._bag.add(main._items["bandage"], 2)
	main._bag.add(main._items["cooked_meat"], 1)
	set_hp(main, 1.0)
	check("full hp auto heal idle", not main._auto_heal_tick() and main._bag.count("bandage") == 2)
	set_hp(main, 0.80)
	var before: float = main._player_health.health
	check("80pct auto bandage heals", main._auto_heal_tick() and main._bag.count("bandage") == 1 and main._player_health.health > before, [before, main._player_health.health])
	set_hp(main, 0.50)
	check("50pct auto bandage first meat kept", main._auto_heal_tick() and main._bag.count("bandage") == 0 and main._bag.count("cooked_meat") == 1, main._bag.counts)
	# No bandages left: meat is the second check.
	set_hp(main, 0.50)
	check("50pct meat second check", main._auto_heal_tick() and main._bag.count("cooked_meat") == 0 and main._meat_hot_left > 0.0, main._meat_hot_left)
	# HoT ticking at 60% with a bandage: bandage answers, no loop.
	main._bag.add(main._items["bandage"], 1)
	set_hp(main, 0.60)
	main._meat_hot_left = 6.0
	check("hot bandage breaks loop", main._auto_heal_tick() and main._bag.count("bandage") == 0)
	# Hurt, nothing usable, grasses in bag: crafts bandage.
	main._bag.counts.clear()
	main._bag.items.clear()
	main._bag.add(main._items["herb"], 3)
	set_hp(main, 0.60)
	check("hurt empty crafts bandage", main._auto_heal_tick() and main._bag.count("bandage") == 1 and main._bag.count("herb") == 0, main._bag.counts)
	set_hp(main, 0.60)
	check("crafted bandage then used", main._auto_heal_tick() and main._bag.count("bandage") == 0 and main._player_health.health > main._max_health * 0.6)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

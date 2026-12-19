extends SceneTree
## Atlas pass behavior pins: heroic leap physics, iron sword
## consumes wooden sword in auto-craft, bleed visible/slow.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Leap: higher than old 3.13m, rise faster, fall faster still.
	var player: Node = load("res://game/player.gd").new()
	root.add_child(player)
	player.press_heroic_leap()
	var v: float = player.velocity.y
	var g_rise: float = player.leap_gravity()
	var height := v * v / (2.0 * g_rise)
	var rise_t := v / g_rise
	player.velocity.y = -1.0
	var g_fall: float = player.leap_gravity()
	var fall_t := sqrt(2.0 * height / g_fall)
	check("leap launch hard", v >= 15.0, v)
	check("leap higher than old floaty", height > 3.5, height)
	check("leap rise fast not floating", rise_t < 0.55, rise_t)
	check("leap fall gravity beats rise", g_fall > g_rise, [g_rise, g_fall])
	check("leap fall faster than rise", fall_t < rise_t, [rise_t, fall_t])
	player.free()

	# Bleed: cap5, tick unmitigated, slow 0.85, visible label.
	var body := Node3D.new()
	root.add_child(body)
	var health: Node = load("res://addons/combat/health.gd").new()
	health.name = "Health"
	health.max_health = 100.0
	health.health = 100.0
	health.armor = 50.0
	health.shield = 50.0
	body.add_child(health)
	var se: Node = load("res://addons/status_effects/status_effects.gd").new()
	se.name = "StatusEffects"
	body.add_child(se)
	for i in 7:
		se.apply_stack("bleed", 1.0, 5.0, null, 5)
	check("bleed stacks cap 5", int(se.stacks["bleed"]) == 5, se.stacks)
	check("sword slow stacks cap 3", is_equal_approx(
		float(body.get_meta("slow_mult")), 0.614125)
		and int(body.get_meta("slow_stacks", 0)) == 3,
		[body.get_meta("slow_mult"), body.get_meta("slow_stacks", 0)])
	check("no bleed word label", body.get_node_or_null("BleedLabel") == null)
	se._process(1.0)
	var dmg_num: Label3D = body.get_node_or_null("BleedDamage")
	check("bleed damage number pops", dmg_num != null and dmg_num.text == "5",
		dmg_num.text if dmg_num else "none")
	check("blood splatter on tick", body.get_node_or_null("BloodSplatter") != null)
	check("bleed ticks unmitigated past armor shield", health.health == 95.0 and health.shield == 50.0,
		[health.health, health.shield])
	# Positive control: expiry clears slow, still no word label.
	se._process(10.0)
	check("bleed expiry clears slow", float(body.get_meta("slow_mult")) == 1.0)
	check("bleed expiry no word label", body.get_node_or_null("BleedLabel") == null)
	body.free()

	# Craft sequence on real main scene: axe, pickaxe, wooden,
	# then iron consumes wooden, slot1/attacker/held = sword,
	# and auto-craft never remakes wooden over iron.
	var scene: PackedScene = load("res://game/main.tscn")
	var main: Node = scene.instantiate()
	root.add_child(main)
	await process_frame
	main._transition_stage = -1
	main.build_act(0)
	await physics_frame
	main._class_id = "shield"
	main._player.set_class("shield")
	main._started = true
	main._transition_stage = -1
	main._farming = false
	# Wooden sword recipe is 3 wood + 3 grasses (herb).
	for id in ["wood", "stone", "iron_ore", "herb"]:
		main._bag.add(main._items[id], 30)
	for i in 8:
		main._auto_craft_tick()
	var titles: Array = main._abilities.weapons.map(func(w): return str(w.title))
	check("iron sword crafted", "Sword" in titles, titles)
	check("wooden sword consumed", not ("Wooden Sword" in titles), titles)
	check("equipped is iron sword", str(main._equipped.title) == "Sword", main._equipped.title)
	check("attacker weapon iron sword", str(main._player_attacker.weapon.title) == "Sword")
	main._farming = false
	main._sync_equipped_weapon()
	main._hotbar._auto_assign()
	check("hotbar slot1 iron sword", main._hotbar.slot_item(0) == "sword", main._hotbar.slot_item(0))
	main._refresh_player_weapon()
	var anim: Node = main._body_anim(main._player)
	check("held visual iron sword", anim != null
		and anim.held.node != null and anim.held.shown == "Sword",
		anim.held.shown if anim else "no anim")
	# More ticks with wood in bag must not remake wooden over iron.
	for i in 4:
		main._auto_craft_tick()
	titles = main._abilities.weapons.map(func(w): return str(w.title))
	check("wooden never remade over iron", not ("Wooden Sword" in titles)
		and str(main._equipped.title) == "Sword", titles)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

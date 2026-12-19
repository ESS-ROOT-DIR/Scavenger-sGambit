extends SceneTree
## Zephyr dagger equip: auto-craft sequence slot1/attacker/held/
## stab animation, armor craft never steals weapon, dagger cd 0.1.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Dagger cooldown 0.1 every tier, Zephyr and Lilith share line.
	for id in ["dagger", "stone_dagger", "iron_dagger", "mithril_double_daggers"]:
		var w: Resource = load("res://data/weapons/%s.tres" % id)
		check("dagger cooldown 0.1 " + id, float(w.cooldown) == 0.1, w.cooldown)
	# Attack style stab, never punch, every dagger title.
	var limb: Node = load("res://addons/anim/limb_anim.gd").new()
	for title in ["Stone Dagger", "Iron Dagger", "Mithril Double Daggers"]:
		var w2: Resource = load("res://data/weapons/%s.tres" % title.to_lower().replace(" ", "_"))
		limb.play(w2)
		check("stab animation " + title, limb._style == "stab", limb._style)
	limb.free()

	var scene: PackedScene = load("res://game/main.tscn")
	var main: Node = scene.instantiate()
	root.add_child(main)
	await process_frame
	main._transition_stage = -1
	main.build_act(0)
	await physics_frame
	main._class_id = "climber"
	main._player.set_class("climber")
	main._started = true
	main._transition_stage = -1
	if "armory" not in main._meta.unlocks:
		main._meta.unlocks.append("armory")
	for id in ["wood", "stone", "iron_ore", "mithril", "herb", "hide"]:
		main._bag.add(main._items[id], 40)
	# A resource node seeded within auto-farm range of
	# spawn flips _farming during the awaited frames;
	# farming legitimately keeps the tool in attacker/
	# held while equipped/hotbar take the dagger. This
	# pin is the equip sequence: start not farming.
	main._farming = false
	# Axe, pickaxe, stone dagger, cloth armor interleaved by priority.
	for i in 10:
		main._auto_craft_tick()
	var titles: Array = main._abilities.weapons.map(func(w): return str(w.title))
	check("mithril double daggers crafted", "Mithril Double Daggers" in titles, titles)
	check("lower dagger tiers consumed", not ("Stone Dagger" in titles)
		and not ("Iron Dagger" in titles), titles)
	check("equipped mithril dagger", str(main._equipped.title) == "Mithril Double Daggers",
		main._equipped.title if main._equipped else "none")
	check("attacker mithril dagger",
		str(main._player_attacker.weapon.title) == "Mithril Double Daggers",
		main._player_attacker.weapon.title if main._player_attacker.weapon else "none")
	main._hotbar._auto_assign()
	check("hotbar slot1 mithril dagger",
		main._hotbar.slot_item(0) == "mithril_double_daggers", main._hotbar.slot_item(0))
	check("hotbar slot4 armor", str(main._hotbar.slot_item(3)).ends_with("_armor"),
		main._hotbar.slot_item(3))
	main._refresh_player_weapon()
	var anim: Node = main._body_anim(main._player)
	check("held visual has parts", anim != null
		and anim.held.node != null
		and anim.held.shown == "Mithril Double Daggers"
		and anim.held.node.get_child_count() > 0,
		anim.held.node.get_child_count() if anim and anim.held.node else -1)
	# Armor craft must not steal weapon: force next armor step craft
	# with dagger equipped, attacker/slot1 stay dagger.
	var before_title := str(main._player_attacker.weapon.title)
	main.set_meta("armor_step", 1)
	main._bag.add(main._items["hide"], 10)
	for i in 6:
		main._auto_craft_tick()
	check("armor craft keeps attacker dagger",
		str(main._player_attacker.weapon.title) == before_title,
		main._player_attacker.weapon.title)
	main._hotbar._auto_assign()
	check("armor craft keeps slot1 dagger",
		main._hotbar.slot_item(0) == "mithril_double_daggers", main._hotbar.slot_item(0))
	check("armor in slot4 after craft",
		str(main._hotbar.slot_item(3)).ends_with("_armor"), main._hotbar.slot_item(3))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

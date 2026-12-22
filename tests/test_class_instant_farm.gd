extends SceneTree
## Micheal 2026-12-19: Artemis+Vesta instant farm Grasses
## whole node, Merlin instant farms vegetation that is not
## Grasses and never trees (no such match node ships yet, so
## he instant-farms nothing current), Wukong instant farms
## whole trees, Atlas instant mines rock except Gold.
## Whole node = every remaining yield unit at once.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
func start(main: Node, class_id: String) -> void:
	main._reset_run(false)
	main._start_run(class_id)
	finish_transition(main)
	main._bag.counts.clear()
	main._bag.items.clear()
	main._nodes.clear()
	main._farm_cooldown = 0.0
	main._touch.attack_held = false
func place(main: Node, kind: String, tier: int, item_id: String, health: float) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var node: Node3D = main._make_node(kind, main._player.global_position.x + 1.0, main._player.global_position.z, rng)
	node.global_position = main._player.global_position + Vector3(1, 0, 0)
	node.set_meta("tier", tier)
	node.item = main._items[item_id]
	node.health_node.max_health = health
	node.health_node.health = health
	main._nodes.append(node)
	return node
func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	# Artemis: tier-1 Grasses, 18 HP = 1 yield x 2 grasses.
	start(main, "archer")
	var herb := place(main, "herb", 1, "herb", 18.0)
	main._auto_farm()
	check("artemis grasses whole node", main._bag.count("herb") == 2 and herb.depleted() and not herb.visible, [main._bag.count("herb"), herb.health_node.health])
	# Bow crafted consumes the dagger: bow-only Artemis must
	# still farm (hands), never a projectile, never nothing.
	start(main, "archer")
	main._abilities.weapons.clear()
	main._abilities.weapons.append(load("res://data/weapons/bow.tres"))
	var bow_herb := place(main, "herb", 1, "herb", 18.0)
	main._auto_farm()
	check("bow-only artemis grasses still farm", main._bag.count("herb") == 2 and bow_herb.depleted(), [main._bag.count("herb"), bow_herb.health_node.health])
	start(main, "archer")
	main._abilities.weapons.clear()
	main._abilities.weapons.append(load("res://data/weapons/bow.tres"))
	var bow_tree := place(main, "tree", 1, "wood", 36.0)
	main._auto_farm()
	for i in 40:
		await physics_frame
	check("bow-only artemis tree takes hand swing", bow_tree.health_node.health < 36.0, bow_tree.health_node.health)
	check("bow-only farm tool is hands not projectile", str(main._farm_tool_for(bow_tree).title) == "Fists" and str(main._farm_tool_for(bow_tree).mode) != "projectile")
	# Vesta: tier-3 herbs, 54 HP at 24 vegetation
	# yield damage (halved 2026-12-20) = 2 yields
	# x 4 herbs. Round ninety-six stale count moved.
	start(main, "healer")
	var herb3 := place(main, "herb", 3, "herb", 54.0)
	main._auto_farm()
	check("vesta grasses tier3 whole node", main._bag.count("herb") == 8 and herb3.depleted(), [main._bag.count("herb"), herb3.health_node.health])
	# Partial node: banked 6 + remaining 6 HP still pays its yield.
	start(main, "archer")
	var partial := place(main, "herb", 1, "herb", 6.0)
	partial.set_meta("yield_bank", 6.0)
	main._auto_farm()
	check("partial grasses remainder pays", main._bag.count("herb") == 2 and partial.depleted(), main._bag.count("herb"))
	# Merlin: trees are Wukong's, never his. Tier-2 tree in
	# reach pays him nothing whole.
	start(main, "mage")
	var tree := place(main, "tree", 2, "ironwood", 72.0)
	main._auto_farm()
	check("merlin tree not instant", not main._class_instant_farms(tree) and not tree.depleted() and main._bag.count("ironwood") == 0, [main._bag.count("ironwood"), tree.health_node.health])
	check("merlin grasses not instant", not main._class_instant_farms(place(main, "herb", 1, "herb", 18.0)))
	check("merlin non-vegetation not instant", not main._class_instant_farms(place(main, "rock", 1, "stone", 36.0)) and not main._class_instant_farms(place(main, "iron", 1, "iron_ore", 48.0)) and not main._class_instant_farms(place(main, "gold", 1, "gold_ore", 120.0)))
	# Wukong: tier-2 tree whole node, 72 HP at 24
	# vegetation yield damage = 3 yields x 2.
	start(main, "monk")
	var monk_tree := place(main, "tree", 2, "ironwood", 72.0)
	main._auto_farm()
	check("wukong tree whole node", main._bag.count("ironwood") == 6 and monk_tree.depleted(), [main._bag.count("ironwood"), monk_tree.health_node.health])
	check("wukong grasses not instant", not main._class_instant_farms(place(main, "herb", 1, "herb", 18.0)))
	# Atlas: tier-3 rock is mithril, 108 HP = 9 yields x 3.
	start(main, "shield")
	var mithril := place(main, "rock", 3, "mithril", 108.0)
	mithril.set_meta("mithril", true)
	main._auto_farm()
	check("atlas mithril whole node", main._bag.count("mithril") == 27 and mithril.depleted(), [main._bag.count("mithril"), mithril.health_node.health])
	# Atlas: iron vein, 48 HP = 4 yields x 1 iron ore.
	start(main, "shield")
	var iron := place(main, "iron", 1, "iron_ore", 48.0)
	main._auto_farm()
	check("atlas iron whole node", main._bag.count("iron_ore") == 4 and iron.depleted(), [main._bag.count("iron_ore"), iron.health_node.health])
	# Atlas: Gold excluded, normal swing does not deplete it.
	start(main, "shield")
	var gold := place(main, "gold", 1, "gold_ore", 120.0)
	var gold_before: int = main._stats["gold"]
	main._auto_farm()
	check("atlas gold excluded", not main._class_instant_farms(gold) and not gold.depleted() and main._stats["gold"] == gold_before, [gold.health_node.health, main._stats["gold"]])
	check("atlas tree not instant", not main._class_instant_farms(place(main, "tree", 1, "wood", 36.0)))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

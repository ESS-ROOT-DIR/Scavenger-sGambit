extends SceneTree
## Artemis stone dagger start/no fists, hunting bow first craft,
## rabbits attracted to Artemis never flee her, grasses 4x original.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._start_run("archer")
	main._transition_stage = -1
	main.build_act(0)
	await physics_frame
	main._transition_stage = -1
	main._started = true
	# Grasses doubled again: 4x first pass, other kinds untouched.
	var herbs := 0
	for node in main._nodes:
		if node.kind == "herb":
			herbs += 1
	check("grasses present", herbs > 0 and herbs % 4 == 0, herbs)
	check("grasses exact 4x original", (main._nodes.size() - 110) * 4 == herbs * 3,
		"total %d herbs %d" % [main._nodes.size(), herbs])
	check("non-grasses spawns untouched", (main._nodes.size() - herbs) + herbs / 4 == 110,
		"total %d herbs %d" % [main._nodes.size(), herbs])
	# Artemis starts stone dagger in hand, no fists anywhere.
	check("artemis best stone dagger", str(main._best_weapon().title) == "Stone Dagger",
		main._best_weapon().title)
	check("artemis equipped stone dagger", str(main._equipped.title) == "Stone Dagger",
		main._equipped.title)
	check("artemis attacker stone dagger", str(main._player_attacker.weapon.title) == "Stone Dagger",
		main._player_attacker.weapon.title)
	check("artemis slot1 stone dagger", main._hotbar.slot_item(0) == "stone_dagger",
		main._hotbar.slot_item(0))
	check("artemis no fists carried",
		not main._abilities.weapons.any(func(w): return str(w.title) == "Fists"))
	main._refresh_player_weapon()
	var anim: Node = main._body_anim(main._player)
	check("artemis dagger held visual", anim != null
		and anim.held.node != null
		and anim.held.shown == "Stone Dagger",
		anim.held.shown if anim else "no anim")
	# Rival Artemis same start.
	var rival_archer: Node = main._rivals[1]
	check("rival artemis stone dagger no fists",
		str(rival_archer.attacker.weapon.title) == "Stone Dagger"
		and not rival_archer.abilities.weapons.any(func(w): return str(w.title) == "Fists"),
		"attacker %s weapons %s" % [rival_archer.attacker.weapon.title, str(rival_archer.abilities.weapons.map(func(w): return str(w.title)))])
	# Hunting bow first craft: rope prerequisite, then bow,
	# before axe/pickaxe even with tool materials in bag.
	main._bag.counts.clear()
	main._bag.items.clear()
	main._bag.max_slots = 0
	for id in ["wood", "herb", "stone"]:
		main._bag.add(main._items[id], 10)
	main._auto_craft_tick()
	check("first craft step rope for bow", main._bag.count("rope") == 1
		and str(main._best_weapon().title) == "Stone Dagger"
		and not main._abilities.weapons.any(func(w): return str(w.title) in ["Axe", "Pickaxe"]),
		"rope %d weapon %s" % [main._bag.count("rope"), main._best_weapon().title])
	main._auto_craft_tick()
	main._farming = false
	main._sync_equipped_weapon()
	check("hunting bow crafted first weapon", str(main._best_weapon().title) == "Bow"
		and str(main._equipped.title) == "Bow"
		and str(main._player_attacker.weapon.title) == "Bow",
		main._best_weapon().title)
	check("bow slot1 dagger consumed no fists", main._hotbar.slot_item(0) == "bow"
		and not main._abilities.weapons.any(func(w): return str(w.title) in ["Stone Dagger", "Fists"]),
		main._hotbar.slot_item(0))
	check("no axe pickaxe before bow",
		not main._abilities.weapons.any(func(w): return str(w.title) in ["Axe", "Pickaxe"]))
	# Rabbits attracted to Artemis, never run from her.
	var rabbit: Node = null
	for creature in main._creatures:
		if creature.kind == "rabbit":
			rabbit = creature
	check("rabbit exists", rabbit != null)
	if rabbit != null:
		for rival in main._rivals:
			rival.global_position = Vector3(50, 2, 50)
		main._player.global_position = Vector3(0, 2, 0)
		rabbit.global_position = Vector3(10, 2, 0)
		rabbit.velocity = Vector3.ZERO
		rabbit.brain.enabled = true
		main._tick_creatures(0.016)
		var to_her: Vector3 = main._player.global_position - rabbit.global_position
		to_her.y = 0.0
		check("rabbit flee brain off near artemis", not rabbit.brain.enabled)
		check("rabbit moves toward artemis not away",
			rabbit.velocity.dot(to_her.normalized()) > 4.0, rabbit.velocity)
		rabbit.global_position = main._player.global_position + Vector3(1, 0, 0)
		rabbit.velocity = Vector3(4.5, 0, 0)
		main._tick_creatures(0.016)
		check("rabbit stops at artemis feet",
			Vector2(rabbit.velocity.x, rabbit.velocity.z).length() < 0.01, rabbit.velocity)
		# Positive control: no Artemis in sight, flee resumes.
		main._class_id = "shield"
		main._tick_creatures(0.016)
		check("rabbit flee resumes without artemis", rabbit.brain.enabled
			and str(rabbit.brain.behaviour) == "flee",
			"enabled %s behaviour %s started %s stun %s alive %s" % [rabbit.brain.enabled, rabbit.brain.behaviour, main._started, rabbit.get_meta("stun_left", 0.0), rabbit.alive])
	var ws: Resource = load("res://data/recipes/wooden_sword.tres")
	check("wooden sword recipe 3 wood 3 grasses",
		int(ws.inputs.get("wood", 0)) == 3 and int(ws.inputs.get("herb", 0)) == 3,
		ws.inputs)
	print("FAILURES ", failures)
	quit(1 if failures else 0)

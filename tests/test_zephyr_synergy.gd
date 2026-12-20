extends SceneTree
## Zephyr synergy pins (Micheal): double-jump landing 3x
## damage + 3x bleed, higher drop 5x/5x, bleed graded by
## dagger tier, grapple success stun 5s radius 3m.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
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
	# Exact multipliers and tier grading.
	check("double jump landing mult 3", main._zephyr_landing_mult(1.5) == 3.0)
	check("higher drop mult 5", main._zephyr_landing_mult(3.0) == 5.0)
	var stone_w: Resource = load("res://data/weapons/stone_dagger.tres")
	var iron_w: Resource = load("res://data/weapons/iron_dagger.tres")
	var mithril_w: Resource = load("res://data/weapons/mithril_double_daggers.tres")
	check("stone bleed scales weapon 3x", is_equal_approx(main._zephyr_bleed_dps(stone_w, 3.0), 1.8))
	check("iron bleed scales weapon 3x", is_equal_approx(main._zephyr_bleed_dps(iron_w, 3.0), 2.7))
	check("mithril bleed scales weapon 5x", is_equal_approx(main._zephyr_bleed_dps(mithril_w, 5.0), 3.5))
	check("bleed scales with weapon damage", main._zephyr_bleed_dps(stone_w, 3.0) < main._zephyr_bleed_dps(iron_w, 3.0))
	# Equip iron dagger, foe at melee range.
	var dagger: Resource = load("res://data/weapons/iron_dagger.tres").duplicate()
	dagger.damage_variance = 0.0
	main._abilities.weapons.append(dagger)
	main._equipped = dagger
	if main._abilities.get("crit_chance") != null:
		main._abilities.crit_chance = 0.0
	var foe: Node3D = main._rivals[0]
	foe.global_position = main._player.global_position + Vector3(1.5, 0, 0)
	foe.health_node.max_health = 1000.0
	foe.health_node.health = 1000.0
	foe.health_node.armor = 0.0
	foe.health_node.shield = 0.0
	foe.health_node.team = "rival"
	# Grapple success arrival: 5s stun inside 3m,
	# far foe untouched (Micheal 2026-12-20 03:50).
	var far: Node3D = main._rivals[1]
	far.global_position = main._player.global_position + Vector3(10, 0, 0)
	far.set_meta("stun_left", 0.0)
	main._zephyr_grapple_arrival()
	check("grapple success stuns 5s in 3m", float(foe.get_meta("stun_left", 0.0)) == 5.0,
		foe.get_meta("stun_left", 0.0))
	check("grapple arrival far foe untouched", float(far.get_meta("stun_left", 0.0)) == 0.0)
	# 3x landing: iron dagger 9 * 3 = 27 base, bleed 9*0.1*3=2.7 dps.
	main._player.air_jump_used = true
	main._zephyr_landing_slam(1.5)
	var se: Node = foe.get_node_or_null("StatusEffects")
	check("3x slam damages foe", foe.health_node.health < 1000.0, foe.health_node.health)
	check("3x bleed dps applied", se != null and is_equal_approx(float(se._dps.get("bleed", 0.0)), 2.7),
		se._dps if se else "none")
	check("air jump consumed on landing", not main._player.air_jump_used)
	# Bleed tick: damage number + splatter, no word label.
	if se:
		var before: float = foe.health_node.health
		se._process(1.0)
		check("bleed tick damage", foe.health_node.health < before,
			[before, foe.health_node.health])
		check("bleed number pops", foe.get_node_or_null("BleedDamage") != null)
		check("blood splatter ticks", foe.get_node_or_null("BloodSplatter") != null)
		check("no word label", foe.get_node_or_null("BleedLabel") == null)
	# 5x higher drop: bleed 9*0.1*5=4.5 dps with iron.
	foe.health_node.health = 1000.0
	if se:
		se.free()
	main._zephyr_landing_slam(3.0)
	se = foe.get_node_or_null("StatusEffects")
	check("5x slam damages foe more", foe.health_node.health < 1000.0 - 27.0,
		foe.health_node.health)
	check("5x bleed dps applied", se != null and is_equal_approx(float(se._dps.get("bleed", 0.0)), 4.5),
		se._dps if se else "none")
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

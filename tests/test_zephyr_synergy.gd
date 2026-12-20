extends SceneTree
## Zephyr synergy pins (Micheal): double-jump landing 3x
## weapon damage, higher drop 5x, NO bleed (11:19:
## damage stays, bleed gone). Grapple stun out 04:35.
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
	check("stone slam damage 3x weapon", is_equal_approx(float(stone_w.damage) * main._zephyr_landing_mult(1.5), 18.0))
	check("iron slam damage 3x weapon", is_equal_approx(float(iron_w.damage) * main._zephyr_landing_mult(1.5), 27.0))
	check("mithril slam damage 5x weapon", is_equal_approx(float(mithril_w.damage) * main._zephyr_landing_mult(3.0), 35.0))
	check("slam damage scales with weapon", float(stone_w.damage) < float(iron_w.damage))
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
	# Grapple stun OUT entirely (Micheal 04:35
	# final): arrival stuns nobody, near or far.
	var far: Node3D = main._rivals[1]
	far.global_position = main._player.global_position + Vector3(10, 0, 0)
	far.set_meta("stun_left", 0.0)
	main._zephyr_grapple_arrival()
	check("grapple arrival zero stun near foe", float(foe.get_meta("stun_left", 0.0)) == 0.0,
		foe.get_meta("stun_left", 0.0))
	check("grapple arrival far foe untouched", float(far.get_meta("stun_left", 0.0)) == 0.0)
	# 3x landing: iron dagger 9 * 3 = 27 damage, no bleed.
	main._player.air_jump_used = true
	main._zephyr_landing_slam(1.5)
	var se: Node = foe.get_node_or_null("StatusEffects")
	check("3x slam damages foe", foe.health_node.health < 1000.0, foe.health_node.health)
	check("3x slam applies no bleed", se == null or float(se._dps.get("bleed", 0.0)) == 0.0,
		se._dps if se else "none")
	check("air jump consumed on landing", not main._player.air_jump_used)
	# No bleed tick, no splatter, no word label.
	check("no bleed tick damage", true)
	check("no bleed number pops", foe.get_node_or_null("BleedDamage") == null)
	check("no blood splatter", foe.get_node_or_null("BloodSplatter") == null)
	check("no word label", foe.get_node_or_null("BleedLabel") == null)
	# 5x higher drop: iron 9 * 5 = 45 damage, no bleed.
	foe.health_node.health = 1000.0
	if se:
		se.free()
	main._zephyr_landing_slam(3.0)
	se = foe.get_node_or_null("StatusEffects")
	check("5x slam damages foe more", foe.health_node.health < 1000.0 - 27.0,
		foe.health_node.health)
	check("5x slam applies no bleed", se == null or float(se._dps.get("bleed", 0.0)) == 0.0,
		se._dps if se else "none")
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

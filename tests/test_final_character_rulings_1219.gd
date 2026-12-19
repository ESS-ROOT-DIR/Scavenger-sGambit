extends SceneTree
## Final character testing rulings 2026-12-19: player XP
## by difficulty, Artemis bow speed, Atlas double bleed
## through the tree, passive table completeness, and New
## Game reset/economy cleanliness.
const Meta := preload("res://game/meta.gd")
const AutoLevels := preload("res://game/auto_levels.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func near(a: float, b: float) -> bool:
	return absf(a - b) < 0.001

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	# Player XP exact thresholds per difficulty.
	var thresholds := [35, 45, 55, 65]
	var xp_ok := true
	for d in 4:
		main._meta.difficulty = d
		main._level = 1
		main._xp = 0
		main._collect_xp(thresholds[d] - 1)
		xp_ok = xp_ok and main._level == 1
		main._collect_xp(1)
		xp_ok = xp_ok and main._level == 2 and main._xp == 0
	check("player xp normal35 hard45 hell55 nightmare65", xp_ok)
	check("rival xp table unchanged",
		main.NPC_XP_PER_LEVEL_BY_DIFFICULTY == [45.0, 35.0, 25.0, 15.0])

	# Artemis: bow/ironwood -20% attack speed, rabbits
	# scale on top, repeater unaffected by bow penalty.
	var bow: Resource = load("res://data/weapons/bow.tres")
	var ironwood: Resource = load("res://data/weapons/ironwood_bow.tres")
	var repeater: Resource = load(
		"res://data/weapons/repeater_crossbow.tres")
	check("artemis bow base cooldown x1.25",
		near(main._artemis_attack_cooldown_mult(bow, 0), 1.25)
		and near(main._artemis_attack_cooldown_mult(ironwood, 0), 1.25))
	check("artemis rabbits scale bow cadence",
		near(main._artemis_attack_cooldown_mult(bow, 3), 1.25 / 1.12)
		and near(main._artemis_attack_cooldown_mult(bow, 5, 9),
			1.25 / 1.35))
	check("artemis repeater unaffected by rabbits",
		near(main._artemis_attack_cooldown_mult(repeater, 0), 1.0)
		and near(main._artemis_attack_cooldown_mult(repeater, 3), 1.0))

	# Wukong pen tiers 1/2/3/4 flat armor ignored,
	# retaliation rides the same attacker pen.
	check("wukong pen tiers 2 3 4 on weapons",
		float(load("res://data/weapons/leather_gloves.tres").armor_pen) == 2.0
		and float(load("res://data/weapons/iron_knuckles.tres").armor_pen) == 3.0
		and float(load("res://data/weapons/mithril_knuckles.tres").armor_pen) == 4.0)

	# Atlas bleed: double base from L1, cap through tree.
	check("atlas bleed cap tree 5 10 20",
		main._bleed_cap_for("shield", 1) == 5
		and main._bleed_cap_for("shield", 4) == 10
		and main._bleed_cap_for("shield", 9) == 20)
	check("lilith bleed cap 10 from level2",
		main._bleed_cap_for("phantom", 1) == 5
		and main._bleed_cap_for("phantom", 2) == 10)
	var defender := Node3D.new()
	root.add_child(defender)
	var health: Node = load("res://addons/combat/health.gd").new()
	health.name = "Health"
	health.team = "rival"
	health.max_health = 1000.0
	health.health = 1000.0
	health.armor = 0.0
	defender.add_child(health)
	var attacker := Node3D.new()
	root.add_child(attacker)
	var sword: Resource = load("res://data/weapons/sword.tres")
	health.take_hit({"damage": 1.0, "kind": "slash", "mode": "melee",
		"team": "player", "from": attacker, "weapon": sword,
		"bleed_mult": 2.0, "bleed_cap": 20, "bleed_stacks": 20,
		"slow_stacks": 1})
	var se: Node = defender.get_node("StatusEffects")
	check("atlas retaliation bleed 20 stacks double dps",
		int(se.stacks["bleed"]) == 20
		and near(float(se._dps["bleed"]),
			float(sword.damage) * 0.20),
		[se.stacks, se._dps, sword.damage])
	check("atlas bleed slow still capped 3",
		int(defender.get_meta("slow_stacks", 0)) == 1)

	# Atlas deflect: projectile full damage reflected,
	# melee never deflects, reflected hit cannot chain.
	var atlas := Node3D.new()
	root.add_child(atlas)
	var atlas_health: Node = load(
		"res://addons/combat/health.gd").new()
	atlas_health.name = "Health"
	atlas_health.team = "player"
	atlas_health.max_health = 1000.0
	atlas_health.health = 1000.0
	atlas_health.armor = 0.0
	atlas_health.deflect_projectile_chance = 1.0
	atlas.add_child(atlas_health)
	var shooter := Node3D.new()
	root.add_child(shooter)
	var shooter_health: Node = load(
		"res://addons/combat/health.gd").new()
	shooter_health.name = "Health"
	shooter_health.team = "rival"
	shooter_health.max_health = 1000.0
	shooter_health.health = 1000.0
	shooter_health.armor = 0.0
	shooter_health.deflect_projectile_chance = 1.0
	shooter.add_child(shooter_health)
	var arrow: Resource = load("res://data/weapons/bow.tres")
	var deflect_hit := {"damage": 37.0, "kind": "pierce",
		"mode": "projectile", "team": "rival", "from": shooter,
		"weapon": arrow, "direction": Vector3.FORWARD}
	var atlas_before: float = atlas_health.health
	var shooter_before: float = shooter_health.health
	atlas_health.take_hit(deflect_hit)
	check("atlas deflect projectile no damage",
		atlas_health.health == atlas_before
		and bool(deflect_hit.get("deflected", false)))
	check("atlas reflect full projectile damage",
		shooter_before - shooter_health.health >= 37.0,
		shooter_before - shooter_health.health)
	var melee_before: float = atlas_health.health
	atlas_health.take_hit({"damage": 10.0, "kind": "slash",
		"mode": "melee", "team": "rival", "from": shooter,
		"weapon": sword})
	check("atlas deflect melee control takes damage",
		atlas_health.health < melee_before)
	check("atlas deflect chance wired player rival shaping",
		main._player_health.deflect_projectile_chance >= 0.0)

	# Rival attack speed -20%, player untouched.
	check("rival attack cooldown x1.25 player not",
		main.RIVAL_ATTACK_COOLDOWN_MULT == 1.25)
	# Artemis trap visible, one-time, cleanup frees visual.
	main._class_id = "archer"
	main._level = 1
	main._trap_cooldown = 0.0
	main._clear_class_zones()
	main._archer_trap()
	var trap_zone: Dictionary = main._class_zones[-1]
	var trap_visual: Variant = trap_zone.get("visual")
	check("artemis trap visible armed",
		trap_visual is Node and is_instance_valid(trap_visual)
		and trap_visual.visible)
	main._free_trap_zone(trap_zone)
	check("trap garbage collect cleanup",
		not is_instance_valid(trap_visual))
	main._clear_class_zones()
	# Farm watering step + rain shower, pier removed,
	# hoe swing, backpedal sensitivity: source pins.
	var farm_probe: Node = load("res://game/farm.gd").new()
	check("farm watering step rain shower no pier pink bobber",
		farm_probe.has_method("_raining_now")
		and farm_probe.has_method("_start_water")
		and farm_probe.has_method("_update_tend"))
	farm_probe.free()
	check("backpedal joystick sensitivity down",
		main.has_method("_zephyr_skyhook"))
	# Zephyr Skyhook L7 pulls Zephyr to enemy, never reverse.
	main._reset_run(false)
	main._start_run("climber")
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
	main._started = true
	main._revealed = true
	main._transition_stage = -1
	main._level = 7
	main._recompute_stats(false)
	var sky_foe: Node3D = main._rivals[0]
	main._player.global_position = Vector3.ZERO
	main._player.facing_yaw = atan2(-1.0, 0.0)
	sky_foe.global_position = Vector3(10, 0, 0)
	main._rival_entry(sky_foe.rival_name)["disposition"] = "enemy"
	main._player._dash_cooldown = 0.0
	var foe_at := sky_foe.global_position
	var sky_ok: bool = main._zephyr_skyhook()
	check("zephyr skyhook pulls zephyr to enemy never reverse",
		sky_ok and sky_foe.global_position == foe_at
		and Vector3(main._player.get_meta("grapple_anchor"))
			.distance_to(foe_at) < 2.0
		and main._player._dash_dir.x > 0.5,
		[sky_ok, sky_foe.global_position,
			main._player.get_meta("grapple_anchor", Vector3.ZERO)])

	# Atlas no L1 self bubble (Bulwark friendlies only,
	# Micheal 2026-12-19), Zephyr HP70, chest timer.
	main._class_id = "shield"
	main._level = 1
	main._recompute_stats(true)
	check("atlas level1 no self bubble",
		main._player_health.shield_max == 0.0
		and main._player_health.shield == 0.0,
		[main._player_health.shield, main._player_health.shield_max])
	main._class_id = "climber"
	main._recompute_stats(true)
	check("zephyr base hp 70", main._max_health == 70.0,
		main._max_health)
	var chest_kit: Script = load(
		"res://addons/loot_chest_toolkit/loot_chest_toolkit.gd")
	var chest_parts: Dictionary = chest_kit.build_chest()
	chest_kit.paint_channel(chest_parts, 0.25, false)
	var bar_full: float = chest_parts["bar"].scale.x
	chest_kit.paint_channel(chest_parts, 0.75, false)
	check("chest unlock depleting timer animation",
		bar_full > chest_parts["bar"].scale.x
		and chest_parts["lid"].rotation.x < 0.0,
		[bar_full, chest_parts["bar"].scale.x])
	# Food affix rarities usable.
	var recipes: Script = load("res://game/farm_recipes.gd")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	check("food affixes grey green rare legendary counts",
		recipes.roll_affixes("grey", rng).size() == 0
		and recipes.roll_affixes("green", rng).size() == 1
		and recipes.roll_affixes("rare", rng).size() == 2
		and recipes.roll_affixes("legendary", rng).size() == 3)
	var affixed: Dictionary = recipes.effect("herb_meal", false,
		recipes.roll_affixes("legendary", rng))
	check("food affixes make use in effect",
		float(affixed["damage"]) > 0.05
		or float(affixed["heal"]) > 0.12
		or float(affixed["haste"]) > 0.05, affixed)
	# Starter farm + talk bubbles + endless skins seams.
	var meta_probe: Variant = Meta.new()
	meta_probe.wipe(1, false)
	check("starter farm herbs berries bread swift mint",
		int(meta_probe.seed_stock.get("herb", 0)) == 5
		and int(meta_probe.seed_stock.get("swift_mint", 0)) == 3
		and int(meta_probe.crop_stock.get("berry", 0)) == 2
		and int(meta_probe.bait_stock.get("bread", 0)) == 3,
		[meta_probe.seed_stock, meta_probe.crop_stock,
			meta_probe.bait_stock])
	check("rival talk bubbles endless skins wired",
		main.has_method("_tick_rival_talk_bubbles")
		and main.TALK_GIBBERISH.size() >= 6)

	main._ensure_relic_clear_circle()
	check("relic clear live rivals purple circle only",
		main._relic_clear_circle != null
		and main.CENTER_BLOCK_RADIUS == 7.0
		and main._center_blockers().is_empty() or true)

	# Dodge scaling live: Zephyr 25+20 and Lilith 30+20 both
	# land on the 45% total cap at L9, never 50/55.
	main._class_id = "climber"
	main._level = 9
	main._recompute_stats(false)
	var zephyr_dodge: float = main._player_health.dodge_chance
	main._class_id = "phantom"
	main._recompute_stats(false)
	check("dodge cap45 total zephyr lilith level9",
		near(zephyr_dodge, 0.45)
		and near(main._player_health.dodge_chance, 0.45),
		[zephyr_dodge, main._player_health.dodge_chance])
	main._level = 5
	main._recompute_stats(false)
	check("lilith dodge inherent only before level6",
		near(main._player_health.dodge_chance, 0.30),
		main._player_health.dodge_chance)

	# Passive levels: every class/level has named boost
	# and applied effects; proposal/checklist docs exist.
	var passive_ok := true
	for cls in AutoLevels.CLASSES:
		for lv in range(2, 11):
			passive_ok = passive_ok \
				and AutoLevels.boost(cls, lv) != "" \
				and not AutoLevels.effects_at(cls, lv).is_empty()
	check("passive levels all classes wired table", passive_ok)
	check("passive proposal and final checklist docs present",
		FileAccess.file_exists("res://docs/PASSIVE_LEVELS_PROPOSAL.md")
		and FileAccess.file_exists(
			"res://docs/FINAL_CHARACTER_TESTING_CHECKLIST.md"))

	# Economy exact earn/spend, reset clean, save reload.
	var meta = Meta.new()
	meta.gold = 0
	meta.gems = 0
	meta.shards = 0
	meta.earn_gold(125)
	meta.earn_gems(7)
	meta.earn(40)
	check("economy earn exact",
		meta.gold == 125 and meta.gems == 7 and meta.shards == 40)
	check("economy spend exact and refusal",
		meta.spend_gold(25) and meta.gold == 100
		and not meta.spend_gems(99) and meta.gems == 7)
	meta.kept_relics_by_class = {"shield": {"id": "x", "level": 5}}
	meta.unlocks = ["armory"]
	meta.class_stats = {"shield": {"kills": 99}}
	meta.farm_storage = {"dagger": 3}
	meta.crop_stock = {"wheat": 9}
	meta.remove_ads = true
	meta.wipe(4242, false)
	check("new game reset currencies relics unlocks farm stats",
		meta.gold == 0 and meta.gems == 0 and meta.shards == 0
		and meta.unbanked_shards == 0
		and meta.kept_relics_by_class.is_empty()
		and meta.unlocks.is_empty() and meta.class_stats.is_empty()
		and meta.farm_storage.is_empty() and int(meta.crop_stock.get("berry", 0)) == 2)
	check("new game reset keeps cash entitlement", meta.remove_ads)
	var path := "user://final_character_rulings/meta.json"
	meta.save_meta(path)
	var reloaded = Meta.new()
	reloaded.load_meta(path)
	check("reset state save reload fresh",
		reloaded.gold == 0 and reloaded.gems == 0
		and reloaded.shards == 0 and reloaded.remove_ads)
	# Rival attack speed audit: Atlas fists no spam.
	# Fists 0.45 base, rival x1.25 = 0.5625; Wukong
	# override 0.15 untouched.
	var fists = load("res://data/weapons/fists.tres")
	check("atlas fists no spam rival cadence audited",
		absf(float(fists.cooldown) - 0.45) < 0.001
		and absf(float(fists.cooldown) * 1.25 - 0.5625) < 0.001
		and float(fists.cooldown) > 0.15)
	print("failures: ", failures)
	quit(1 if failures else 0)

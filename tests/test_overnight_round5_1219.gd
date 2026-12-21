extends SceneTree
const GameClock := preload(
	"res://addons/game_clock/game_clock.gd")
## Overnight round five pinned remainder (2026-12-19):
## koi meal ready light, windstep, autocraft priority,
## friendly kits team label, mirror talk, prestige seed.
## Each check is behavior with a positive control: the
## thing that must still work is asserted beside the
## thing that must stop.
const Meta := preload("res://game/meta.gd")
const GearAffixes := preload("res://game/gear_affixes.gd")
const RivalFarms := preload("res://game/rival_farms.gd")
const PrestigeGate := preload("res://game/prestige_gate.gd")
const Kit := preload(
	"res://addons/rival_class_abilities/rival_class_abilities.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

class FakeHealth:
	extends RefCounted
	var health := 100.0
	var max_health := 100.0
	var invulnerable := false
	var bubble := 0.0
	var hits: Array = []
	func add_bubble_no_regen(amount: float, _source: String = "") -> void:
		bubble += amount
	func take_hit(hit: Dictionary) -> void:
		hits.append(hit)

class FakeBrain:
	extends RefCounted
	var enabled := true

class FakeBody:
	extends CharacterBody3D
	var alive := true
	var rival_name := "Iris"
	var facing := Vector3(0, 0, -1)
	var brain := FakeBrain.new()
	var health_node := FakeHealth.new()

func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)

func _init() -> void:
	# --- Koi meal: trophy never cooks, chub still does.
	var meta = Meta.new()
	meta.fish_stock = {"ember_koi": 1}
	check("koi only cookable zero total one",
		meta.cookable_fish_total() == 0
		and meta.fish_total() == 1)
	check("take fish refuses lone koi",
		meta.take_fish() == ""
		and int(meta.fish_stock.get("ember_koi", 0)) == 1)
	meta.fish_stock["chub"] = 1
	check("chub cooks koi stays",
		meta.cookable_fish_total() == 1
		and meta.take_fish() == "chub"
		and int(meta.fish_stock.get("ember_koi", 0)) == 1
		and meta.cookable_fish_total() == 0)

	# --- Meal ready light on the real farm panel.
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	farm.meta.fish_stock = {"ember_koi": 1}
	farm.meta.farm_herbs = 0
	farm.meta.embers = 0
	farm._show_bag("oven", true)
	await process_frame
	var basic: Button = farm.find_child(
		"MealCraftButton_basic", true, false)
	check("koi only meal button dark",
		basic != null and basic.modulate == Color(0.45, 0.45, 0.48),
		basic.modulate if basic else "missing")
	farm.meta.fish_stock["chub"] = 1
	farm._show_bag("oven", true)
	await process_frame
	basic = farm.find_child("MealCraftButton_basic", true, false)
	check("cookable fish meal button lit green",
		basic != null
		and basic.modulate == Color(0.55, 1.0, 0.6),
		basic.modulate if basic else "missing")
	farm.meta.fish_stock = {"ember_koi": 1}
	farm._show_bag("grill", true)
	await process_frame
	var grill: Button = farm.find_child(
		"GrillMealButton", true, false)
	check("koi only grill button dark",
		grill != null and grill.modulate == Color(0.45, 0.45, 0.48),
		grill.modulate if grill else "missing")
	farm.queue_free()
	await process_frame

	# --- Windstep: own key, label, every class + normal.
	var wind := GearAffixes.affix_of("legendary", "windstep")
	check("windstep own key label dash cooldown",
		float(wind["effects"].get("windstep_dash_cd", 0.0)) == -0.20
		and not wind["effects"].has("dash_cooldown")
		and "dash cooldown" in GearAffixes.label(wind),
		GearAffixes.label(wind))

	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 0
	main._meta.unlocks = []
	main._meta.kept_relics_by_class = {}
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	main._level = 3
	main._run_relic_affixes = {}
	main._recompute_stats(false)
	var atlas_plain: float = main._player.dash_cooldown_mult
	main._run_relic_affixes = {"keen_edge": wind}
	main._recompute_stats(false)
	check("windstep cuts atlas class dash",
		is_equal_approx(main._player.dash_cooldown_mult,
			atlas_plain * 0.8),
		[atlas_plain, main._player.dash_cooldown_mult])
	main._level = 1
	main._recompute_stats(false)
	check("windstep cuts normal dash",
		is_equal_approx(main._player.dash_cooldown_mult, 2.4),
		main._player.dash_cooldown_mult)
	main._run_relic_affixes = {}
	main._recompute_stats(false)
	check("no windstep normal dash control 3s",
		is_equal_approx(main._player.dash_cooldown_mult, 3.0),
		main._player.dash_cooldown_mult)

	# --- Autocraft priority: weapon/tools before armor,
	# armor before consumables, Artemis rope before armor.
	main._level = 1
	for id in ["wood", "stone", "iron_ore", "hide"]:
		main._bag.add(main._items[id], 3)
	main._auto_craft_tick()
	var titles: Array = main._abilities.weapons.map(
		func(w): return str(w.title))
	check("autocraft axe before iron armor",
		"Axe" in titles
		and int(main.get_meta("armor_step", 0)) == 0,
		[titles, main.get_meta("armor_step", 0)])
	main._auto_craft_tick()
	main._auto_craft_tick()
	check("autocraft armor after tools",
		int(main.get_meta("armor_step", 0)) >= 1,
		main.get_meta("armor_step", 0))

	# --- Mirror talk: nemesis talks with no melee weapon,
	# bubble dies with the body and hides in stealth.
	var rival: Node3D = main._rivals[0]
	# Weekly friend never talks gibberish; stage enemy.
	main._rival_entry(rival.rival_name)["disposition"] = "enemy"
	rival.alive = true
	main._started = true
	main._revealed = true
	main._run_over = false
	rival.global_position = main._player.global_position \
		+ Vector3(1.5, 0, 0)
	var rival_hp: float = rival.health_node.health
	rival.set_meta("nemesis_body", true)
	rival.set_meta("stealthed", false)
	var saved_weapon: Variant = rival.attacker.weapon
	rival.attacker.weapon = null
	GameClock.tick(4.0) # near_since must read as a stamp
	var now := GameClock.now()
	rival.set_meta("talk_near_since", now - 3.0)
	rival.set_meta("talk_player_hp", main._player_health.health)
	rival.set_meta("talk_cooldown_until", 0.0)
	main._tick_rival_talk_bubbles(0.016)
	var bubble: Node3D = rival.get_node_or_null("TalkBubble")
	var bubble_text: Label3D = bubble.get_node_or_null(
		"BubbleText") if bubble else null
	check("mirror nemesis talks without melee weapon",
		bubble != null and bubble.visible and bubble_text != null
		and bubble_text.text != "",
		bubble_text.text if bubble_text else "missing")
	rival.health_node.health = 0.0
	main._tick_rival_talk_bubbles(0.016)
	check("talk bubble hides on death",
		bubble != null and not bubble.visible)
	rival.health_node.health = rival_hp
	rival.set_meta("stealthed", true)
	if bubble: bubble.visible = true
	main._tick_rival_talk_bubbles(0.016)
	check("talk bubble hides in stealth",
		bubble != null and not bubble.visible)
	rival.set_meta("stealthed", false)
	rival.set_meta("nemesis_body", false)
	rival.attacker.weapon = saved_weapon

	# --- Friendly kits: bash team follows disposition.
	for disp in ["friendly", "enemy"]:
		var foe := FakeBody.new()
		root.add_child(foe)
		foe.position = Vector3(3, 0, 0)
		var actor := FakeBody.new()
		root.add_child(actor)
		actor.set_meta("level", 3)
		var hooks := {
			"foe_candidates": func(_r: Node3D) -> Array:
				return [foe],
			"disposition": func(_r: Node3D) -> String:
				return disp,
			"ring": func(_a: Vector3, _c: Color, _r: float) -> void:
				pass,
			"burst": func(_a: Vector3, _c: Color, _n: int,
					_s: float) -> void: pass,
			"add_zone": func(_z: Dictionary) -> void: pass,
			"shield": func(_b: Node3D, _a: float) -> void: pass,
			"set_stealth": func(_b: Node3D, _o: bool) -> void: pass,
			"monk_slow": func(_f: Node3D) -> void: pass,
			"ground": func(d: Vector3) -> Vector3: return d,
			"bomb_material": func() -> Material:
				return StandardMaterial3D.new(),
		}
		Kit.fire(actor, "shield", hooks)
		var want := "player" if disp == "friendly" else "rival"
		check("kit bash team " + disp,
			not foe.health_node.hits.is_empty()
			and str(foe.health_node.hits[0]["team"]) == want,
			foe.health_node.hits)
		foe.queue_free()
		actor.queue_free()

	# --- Prestige seed: tier 0 locked seed unchanged,
	# tier 1 reseeds through the one derivation, weekly
	# cycle advances the prestige base.
	var fresh = Meta.new()
	fresh.world_seed = 424242
	check("prestige tier0 seed base is world seed",
		fresh.prestige_tier() == 0
		and fresh.prestige_seed_base() == 424242)
	fresh.victories = 1
	fresh.victories_by_difficulty = {"3": 1}
	fresh.classes_won = ["shield"]
	fresh.nightmare_nemesis_wins = 1
	check("prestige tier1 seed base reseeds",
		fresh.prestige_tier() == 1
		and fresh.prestige_seed_base()
			== RivalFarms.effective_seed(424242, 1)
		and fresh.prestige_seed_base() != 424242,
		fresh.prestige_seed_base())
	var split := RivalFarms.counts(424242, 1)
	check("prestige split still 1 2 6 1",
		int(split["friendly"]) == 1
		and int(split["neutral"]) == 2
		and int(split["enemy"]) == 6
		and int(split["nemesis"]) == 1, split)
	check("weekly cycle advances prestige base",
		PrestigeGate.cycle_seed(fresh.prestige_seed_base(), 7)
			== RivalFarms.effective_seed(424242, 1) + 7 * 104729)
	fresh.rival_state = {}
	fresh.ensure_rivals()
	var kinds := {}
	for rival_name in fresh.rival_state:
		var kind := str(fresh.rival_state[rival_name]["disposition"])
		kinds[kind] = int(kinds.get(kind, 0)) + 1
	check("ensure rivals prestige split live",
		int(kinds.get("friendly", 0)) == 1
		and int(kinds.get("neutral", 0)) == 2
		and int(kinds.get("nemesis", 0)) == 1, kinds)

	print("failures: ", failures)
	quit(1 if failures else 0)

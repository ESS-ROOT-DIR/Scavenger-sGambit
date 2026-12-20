extends SceneTree
## Round thirty-eight (Micheal 2026-12-20 05:41-05:44):
## rival cards are a readable table, no this-run, no
## lifetime/tracked wording; only player<->rival actions
## record, rival-on-rival and animals never; rival farm
## stock grows and is useful (share/trade/raid).
const RivalCard := preload("res://game/rival_card.gd")
const RivalState := preload("res://game/rival_state.gd")
const RivalFarms := preload("res://game/rival_farms.gd")
const Roster := preload("res://game/rival_roster.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	var RivalCardDyn: Variant = load("res://game/rival_card.gd")
	var RivalFarmsDyn: Variant = load("res://game/rival_farms.gd")
	root.size = Vector2i(2400, 1080)
	# Card table data.
	var state := RivalState.fresh("neutral", 7)
	state["friendship"] = 450
	state["kills_of_player"] = 2
	state["kills_by_player"] = 3
	state["deaths"] = 3
	state["damage_to_player"] = 210
	state["damage_from_player"] = 340
	state["healing_done"] = 55
	state["herbs"] = 12
	state["crops"] = 9
	state["seeds_stock"] = 4
	state["stock_gold"] = 175
	state["shards_banked"] = 6
	var card := RivalCard.build(Roster.entry_for("phantom"), state, {})
	check("card has no run section", not card.has("run"), card.keys())
	check("card has no lifetime section", not card.has("lifetime"),
		card.keys())
	var rows: Array = RivalCardDyn.call("rows", card) \
		if "rows" in RivalCardDyn.get_script_method_list().map(
			func(m): return str(m.get("name", ""))) else []
	check("card rows are label value pairs", rows.size() >= 10
		and rows.all(func(r): return r is Array and r.size() == 2),
		rows)
	var labels := rows.map(func(r): return str(r[0]))
	check("plain stat labels", "Kills" in labels
		and "Deaths" in labels and "Healing" in labels
		and "Damage to you" in labels
		and "Damage from you" in labels, labels)
	var text := "\n".join(RivalCard.lines(card))
	check("no this run wording", "This run" not in text
		and "this run" not in text, text)
	check("no lifetime wording", "Lifetime" not in text
		and "lifetime" not in text, text)
	check("no tracked wording", "Tracked" not in text
		and "tracked" not in text, text)
	check("farm stock rows visible", "Crops" in labels
		and "Seeds" in labels and "Gold" in labels
		and "Shards" in labels and "Herbs" in labels, labels)
	# Farm stock accrual: grows, idempotent per day, capped
	# catch-up, disposition/personality shaped.
	var farms := RivalState.build(4242, null)
	for name in farms:
		farms[name]["disposition"] = "neutral"
	farms["Nyx"]["disposition"] = "nemesis"
	farms["Mara"]["disposition"] = "friendly"
	farms["Mara"]["friendship"] = 800
	farms["Mara"]["gifts_received"] = 5
	var grown: Dictionary = RivalFarmsDyn.call("accrue", farms, 4242, 10) \
		if "accrue" in RivalFarmsDyn.get_script_method_list().map(
			func(m): return str(m.get("name", ""))) else {}
	check("accrue returns state", not grown.is_empty())
	var mara_herbs := int(farms["Mara"].get("herbs", 0))
	check("friendly farm grows herbs", mara_herbs > 0, farms["Mara"])
	check("nemesis stock bigger than neutral",
		int(farms["Nyx"].get("stock_gold", 0))
		+ int(farms["Nyx"].get("shards_banked", 0)) * 50
		> int(farms["Iris"].get("stock_gold", 0))
		+ int(farms["Iris"].get("shards_banked", 0)) * 50,
		[farms["Nyx"], farms["Iris"]])
	var snapshot: Dictionary = farms["Mara"].duplicate(true)
	RivalFarmsDyn.call("accrue", farms, 4242, 10)
	check("accrue same day idempotent",
		int(farms["Mara"]["herbs"]) == int(snapshot["herbs"])
		and int(farms["Mara"]["stock_gold"])
		== int(snapshot["stock_gold"]), farms["Mara"])
	RivalFarmsDyn.call("accrue", farms, 4242, 11)
	check("next day grows again",
		int(farms["Mara"]["herbs"]) >= mara_herbs, farms["Mara"])
	# Interactions: friendly shares, neutral trades for gold,
	# enemy raid steals with grudge, once per day each.
	var share: Dictionary = RivalFarmsDyn.call("interact", farms, "Mara", 11, 0) \
		if "interact" in RivalFarmsDyn.get_script_method_list().map(
			func(m): return str(m.get("name", ""))) else {}
	check("friendly shares free", bool(share.get("ok", false))
		and int(share.get("cost", -1)) == 0
		and not (share.get("goods", {}) as Dictionary).is_empty(),
		share)
	var share2: Dictionary = RivalFarmsDyn.call("interact", farms, "Mara", 11, 0)
	check("share once per day", not bool(share2.get("ok", true)), share2)
	var trade: Dictionary = RivalFarmsDyn.call("interact", farms, "Iris", 11, 100000)
	check("neutral trades for gold", bool(trade.get("ok", false))
		and int(trade.get("cost", 0)) > 0
		and not (trade.get("goods", {}) as Dictionary).is_empty(),
		trade)
	var broke: Dictionary = RivalFarmsDyn.call("interact", farms, "Koda", 11, 0)
	check("trade refuses broke player",
		not bool(broke.get("ok", true)), broke)
	farms["Bram"]["disposition"] = "enemy"
	var grudge_before := int(farms["Bram"].get("grudge", 0))
	var raid: Dictionary = RivalFarmsDyn.call("interact", farms, "Bram", 11, 0)
	check("enemy raid steals, grudge rises",
		bool(raid.get("ok", false))
		and not (raid.get("goods", {}) as Dictionary).is_empty()
		and int(farms["Bram"]["grudge"]) > grudge_before, raid)
	# Weekly carry keeps stock, shards banked clear named.
	var fresh := RivalState.build(999, null)
	RivalState.carry_lifetime(fresh, farms)
	check("weekly carry keeps farm stock",
		int(fresh["Mara"].get("herbs", 0))
		== int(farms["Mara"].get("herbs", 0))
		and int(fresh["Mara"].get("crops", 0))
		== int(farms["Mara"].get("crops", 0)), fresh["Mara"])
	# Recording law live: rival-on-rival and animal actions
	# record nothing; player<->rival records.
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._start_run("shield")
	main._transition_stage = -1
	main._meta.difficulty = 2
	main.build_act(0)
	await physics_frame
	main._transition_stage = -1
	main._started = true
	main._revealed = true
	check("live rivals present", main._rivals.size() >= 2,
		main._rivals.size())
	if main._rivals.size() >= 2:
		var a: Node3D = main._rivals[0]
		var b: Node3D = main._rivals[1]
		var ea: Dictionary = main._rival_entry(main._rival_name_of(a))
		var eb: Dictionary = main._rival_entry(main._rival_name_of(b))
		for e in [ea, eb]:
			e["damage_to_player"] = 0
			e["damage_from_player"] = 0
			e["healing_done"] = 0
			e["deaths"] = 0
		# Rival hits rival: nothing records either side.
		main._score_damage(30.0, {"from": a}, b)
		main._score_damage(30.0, {"from": b}, a)
		check("rival on rival damage not recorded",
			int(ea["damage_to_player"]) == 0
			and int(ea["damage_from_player"]) == 0
			and int(eb["damage_to_player"]) == 0
			and int(eb["damage_from_player"]) == 0, [ea, eb])
		# Player<->rival damage records (positive control).
		main._score_damage(25.0, {"from": a}, main._player)
		main._score_damage(40.0, {"from": main._player}, a)
		check("player rival damage recorded control",
			int(ea["damage_to_player"]) == 25
			and int(ea["damage_from_player"]) == 40, ea)
		# Rival self-heal is not player<->rival healing.
		main._on_rival_healed(18.0, a)
		check("rival self heal not recorded",
			int(ea["healing_done"]) == 0, ea)
		# Death by rival/animal: no deaths record. Death by
		# player records.
		b.health_node.last_attacker = a
		main._on_rival_died(b)
		check("rival killed by rival no death record",
			int(eb["deaths"]) == 0, eb)
	# New game bag empty, period.
	var Meta := load("res://game/meta.gd")
	var fresh_meta: Variant = Meta.new()
	fresh_meta.wipe(7, false)
	check("new game bag empty", fresh_meta.farm_herbs == 0
		and fresh_meta.crop_stock.is_empty()
		and fresh_meta.seed_stock.is_empty()
		and fresh_meta.bait_stock.is_empty()
		and fresh_meta.food_stock.is_empty()
		and fresh_meta.fish_stock.is_empty()
		and int(fresh_meta.seeds) == 0
		and int(fresh_meta.bait) == 0,
		[fresh_meta.crop_stock, fresh_meta.seed_stock,
			fresh_meta.bait_stock])
	# Creator: one body through enter, look change, exit;
	# outfit colour whole outfit.
	var hub: Node = load("res://game/hub.tscn").instantiate() \
		if ResourceLoader.exists("res://game/hub.tscn") else null
	check("hub scene exists", hub != null)
	if hub != null:
		root.add_child(hub)
		await process_frame
		await process_frame
		hub._open_vessel_creator()
		await process_frame
		var creators := hub.find_children(
			"CharacterCreator", "", true, false)
		check("creator one body on enter", creators.size() == 1,
			creators.size())
		hub._apply_vessel_look("farmer")
		var creators2 := hub.find_children(
			"CharacterCreator", "", true, false)
		check("look change no phantom body",
			creators2.size() == 1, creators2.size())
		# Outfit swatch: press a swatch button, whole outfit.
		var creator: Node = hub._vessel_creator
		var before_outfit: Dictionary = \
			creator.data["outfit"].duplicate()
		var pressed := false
		for btn in creator.find_children("*", "Button", true, false):
			if str(btn.name).begins_with("sw_") \
					and str(btn.name) != "sw_" + str(
						before_outfit["primary"]):
				pass
		var Creator := load(
			"res://addons/character_creator/character_creator.gd")
		var d: Dictionary = Creator.default_data()
		Creator.apply_outfit_color(d, "c94f2e")
		check("outfit colour whole outfit data",
			str(d["outfit"]["primary"]) == "c94f2e"
			and str(d["outfit"]["secondary"]) == "c94f2e"
			and str(d["outfit"]["trim"]) == "c94f2e", d["outfit"])
		var body: Node3D = Creator.build(d, "low")
		root.add_child(body)
		var outfit_mats := {}
		for mi in body.find_children("*", "MeshInstance3D",
				true, false):
			var mat: Material = mi.material_override
			if mat is StandardMaterial3D:
				outfit_mats[str(mat.albedo_color)] = true
			elif mat is ShaderMaterial:
				outfit_mats[str(mat.get_shader_parameter(
					"albedo"))] = true
		check("outfit colour reaches built body",
			outfit_mats.has(str(Creator.color_of("c94f2e"))),
			outfit_mats.keys())
		body.queue_free()
		hub._close_vessel_creator()
		var creators3 := hub.find_children(
			"CharacterCreator", "", true, false)
		check("portrait viewports own world no phantom",
			hub._face_viewport.own_world_3d
			and hub._homestead_face_viewport.own_world_3d)
		check("creator exit leaves no phantom",
			creators3.size() == 0, creators3.size())
		hub.queue_free()
	# Plot quad cost: first 500/50/5/1, final 15th
	# 20000/2000/200/40, refuse short any currency.
	var pm: Variant = Meta.new()
	pm.wipe(3, false)
	check("first plot quad cost", pm.plot_cost() == {
		"gold": 500, "shards": 50, "premium": 5, "embers": 1},
		pm.plot_cost())
	pm.gold = 500; pm.shards = 50; pm.gems = 5; pm.embers = 0
	check("plot refuses short embers", not pm.buy_plot()
		and pm.plot_count == 1 and pm.gold == 500)
	pm.embers = 1; pm.gems = 4
	check("plot refuses short premium", not pm.buy_plot())
	pm.gems = 5
	check("plot buys quad control", pm.buy_plot()
		and pm.plot_count == 2 and pm.gold == 0
		and pm.shards == 0 and pm.gems == 0 and pm.embers == 0)
	pm.plot_count = 14
	pm.gift_field_unlocked = true
	check("final plot quad cost", pm.plot_cost() == {
		"gold": 20000, "shards": 2000, "premium": 200,
		"embers": 40}, pm.plot_cost())
	pm.plot_count = 15
	check("15th plot final cap", pm.plot_price() == -1
		and not pm.buy_plot())
	# Accessory colour separate: trims/capes, outfit stays.
	var Creator2 := load(
		"res://addons/character_creator/character_creator.gd")
	var d2: Dictionary = Creator2.default_data()
	Creator2.apply_outfit_color(d2, "3d5c3a")
	Creator2.apply_accessory_color(d2, "c9a44a")
	check("accessory colour trims only",
		str(d2["outfit"]["primary"]) == "3d5c3a"
		and str(d2["outfit"]["secondary"]) == "3d5c3a"
		and str(d2["outfit"]["trim"]) == "c9a44a", d2["outfit"])
	# Rare spawns center-weighted, never buried.
	var Spawn := load("res://game/resource_spawn.gd")
	var srng := RandomNumberGenerator.new()
	srng.seed = 424242
	var means := {}
	for spec in [["tree", 1], ["iron", 1], ["tree", 2],
			["gold", 1], ["iron", 3]]:
		var total := 0.0
		for i in 2000:
			total += Spawn.sample(srng, str(spec[0]),
				int(spec[1])).length()
		means[str(spec[0]) + str(spec[1])] = total / 2000.0
	check("rare mean radius below common",
		float(means["iron1"]) < float(means["tree1"])
		and float(means["tree2"]) < float(means["iron1"])
		and float(means["iron3"]) < float(means["tree2"]),
		means)
	var prints := [Rect2(Vector2(-5, -5), Vector2(10, 10))]
	check("buried inside footprint rejected",
		Spawn.buried(Vector2.ZERO, prints, [])
		and not Spawn.buried(Vector2(20, 0), prints, [])
		and Spawn.buried(Vector2(3, 0), [], [Vector2.ZERO]))
	# Live act: no node inside a structure footprint.
	var live_prints: Array = Spawn.footprints(main._world)
	var buried_count := 0
	for node in main._nodes:
		if Spawn.buried(Vector2(node.position.x,
				node.position.z), live_prints, []):
			buried_count += 1
	check("live nodes none buried in structures",
		buried_count == 0, buried_count)
	# Bleed never carries across acts.
	var se: Node = main._player.get_node_or_null("StatusEffects")
	if se == null:
		se = load("res://addons/status_effects/status_effects.gd").new()
		se.name = "StatusEffects"
		main._player.add_child(se)
	se.apply_stack("bleed", 5.0, 30.0, null, 5, true, "enemy")
	se.apply_stack("poison", 2.0, 30.0, null, 5, false, "enemy")
	main._player.set_meta("slow_left", 5.0)
	main._player.set_meta("stun_left", 3.0)
	main._begin_act_transition(1)
	check("bleed poison slow stun cleared at act boundary",
		int(se.stacks.get("bleed", 0)) == 0
		and int(se.stacks.get("poison", 0)) == 0
		and float(main._player.get_meta("slow_left", 0.0)) == 0.0
		and float(main._player.get_meta("stun_left", 0.0)) == 0.0
		and int(main._player.get_meta("bleed_stacks", 0)) == 0,
		se.stacks)
	# Artemis farm swings spare rabbits; shop smoke.
	main._class_id = "archer"
	main._apply_mobility()
	var atk_src := FileAccess.get_file_as_string(
		"res://addons/combat/attacker.gd")
	check("artemis farm swing spares rabbits",
		bool(main._player_attacker.spare_rabbits_on_farm)
		and "farm_swing" in atk_src
		and 'str(body.get("kind")) == "rabbit"' in atk_src,
		main._player_attacker.spare_rabbits_on_farm)
	var matches: Control = load("res://game/matches.gd").new()
	var mmeta: RefCounted = Meta.new()
	mmeta.shards = 0
	mmeta.unlocks = []
	mmeta.victories_by_difficulty = {}
	matches._meta = mmeta
	var shop_broke: bool = matches._shard_shop_buyable()
	mmeta.shards = 100000
	var rich: bool = matches._shard_shop_buyable()
	check("shard shop smoke only when buyable",
		not shop_broke and rich, [shop_broke, rich])
	matches.free()
	# Rope trap catches neutral Iris; trap+disengage stack.
	var iris: Node3D = main._rivals[0]
	for r in main._rivals:
		if main._rival_name_of(r) == "Iris":
			iris = r
	main._rival_entry("Iris")["disposition"] = "neutral"
	main._class_id = "archer"
	main._level = 1
	main._trap_cooldown = 0.0
	main._archer_trap()
	iris.global_position = main._player.global_position \
		+ Vector3(1, 0, 0)
	main._tick_new_classes(0.016)
	check("rope trap CCs neutral rival walking through",
		float(iris.get_meta("trap_slow_left", 0.0)) > 0.0,
		iris.get_meta("trap_slow_left", 0.0))
	var SlowDyn: Variant = load(
		"res://addons/slow_toolkit/slow_toolkit.gd")
	SlowDyn.apply_stacking(iris, "trap", 2.0, 0.90)
	SlowDyn.apply_stacking(iris, "disengage", 2.0, 0.50)
	var stack_mult: float = SlowDyn.tick_stacking_mult(
		iris, 0.016)
	check("trap and disengage slows stack capped",
		stack_mult <= 0.051 and stack_mult >= 0.049,
		stack_mult)
	# Bag relic tap shows description.
	var relic0: Resource = main._relics[0]
	if str(relic0.id) not in main._run_relics:
		main._run_relics.append(str(relic0.id))
	main._panel_id = ""
	main._toggle_craft_panel()
	var relic_btn: Button = main.find_child(
		"RelicRow_" + str(relic0.id), true, false)
	check("bag relic row tappable", relic_btn != null,
		str(relic0.id))
	if relic_btn != null:
		relic_btn.pressed.emit()
	var detail: Label = main.find_child(
		"RelicDetail", true, false)
	check("relic description shows effect and synergy",
		detail != null
		and str(relic0.description) in detail.text
		and "Synergy:" in detail.text,
		detail.text if detail != null else "none")
	print("FAILURES ", failures)
	quit(1 if failures else 0)

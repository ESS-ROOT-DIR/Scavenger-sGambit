extends SceneTree
## Round forty-four (Micheal 2026-12-20 08:07 EST):
## "neutral Rivals shouldn't be read on minimap and
## when friends hit friends should be green on
## minimap." Correction same minute: "No neutrals
## should not be red." Minimap rival dots by
## disposition: friendly/teammate green, neutral
## amber (never red), enemy/nemesis red.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	var mm = load("res://game/minimap.gd")
	var amber: Color = mm.rival_dot_color("neutral")
	var green: Color = mm.rival_dot_color("friendly")
	var red: Color = mm.rival_dot_color("enemy")
	check("neutral rival dot amber", amber == mm.DOT_AMBER, amber)
	check("neutral rival dot not red",
		amber != red and amber.g > 0.6 and amber.b < 0.4, amber)
	check("friendly rival dot green", green == mm.DOT_GREEN, green)
	check("friend vocab dot green",
		mm.rival_dot_color("friend") == mm.DOT_GREEN)
	check("enemy rival dot red", red == mm.DOT_RED, red)
	check("nemesis rival dot red",
		mm.rival_dot_color("nemesis") == mm.DOT_RED)
	check("aggressive rival dot red",
		mm.rival_dot_color("aggressive") == mm.DOT_RED)
	check("unknown disposition dot red",
		mm.rival_dot_color("") == mm.DOT_RED)
	check("ally override dot green",
		mm.rival_dot_color("nemesis", true) == mm.DOT_GREEN)
	check("amber green red distinct",
		amber != green and green != red and amber != red)
	# Live: minimap reads each rival's saved disposition.
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	for i in 600:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
	var disps := ["neutral", "friendly", "enemy"]
	for i in mini(disps.size(), main._rivals.size()):
		var rival = main._rivals[i]
		var entry: Dictionary = main._rival_entry(
			main._rival_name_of(rival))
		entry["disposition"] = disps[i]
	check("live neutral rival amber dot",
		main._minimap.dot_color_for(main._rivals[0]) == mm.DOT_AMBER,
		main._minimap.dot_color_for(main._rivals[0]))
	check("live friendly rival green dot",
		main._minimap.dot_color_for(main._rivals[1]) == mm.DOT_GREEN,
		main._minimap.dot_color_for(main._rivals[1]))
	check("live enemy rival red dot",
		main._minimap.dot_color_for(main._rivals[2]) == mm.DOT_RED,
		main._minimap.dot_color_for(main._rivals[2]))
	# Nemesis ally (teammate side) reads green, not red.
	var ally = main._rivals[2]
	main._rival_entry(main._rival_name_of(ally))["disposition"] \
		= "nemesis"
	ally.set_meta("nemesis_ally", true)
	check("live nemesis ally green dot",
		main._minimap.dot_color_for(ally) == mm.DOT_GREEN,
		main._minimap.dot_color_for(ally))
	# Oven/grill recipe balance (Micheal 08:10 EST):
	# "Let's try to balance the recipes between the
	# oven and the grill." Cauldron untouched.
	var FR = load("res://game/farm_recipes.gd")
	var Foods = load("res://game/foods.gd")
	check("fishing meal grills",
		FR.station_of("fishing_meal") == "grill")
	check("ember stew grills",
		FR.station_of("ember_stew") == "grill")
	check("pepper skewer grills",
		FR.station_of("pepper_skewer") == "grill")
	check("loaf herb bake, tea broth brew",
		FR.station_of("golden_loaf") == "oven"
		and FR.station_of("herb_meal") == "oven"
		and FR.station_of("storm_tea") == "cauldron"
		and FR.station_of("shadow_broth") == "cauldron")
	check("elixirs stay cauldron",
		FR.station_of("fire_elixir") == "cauldron"
		and FR.station_of("frost_ward") == "cauldron")
	check("basic and rare meals bake from grilled",
		Foods.station_of("basic") == "oven"
		and Foods.station_of("rare") == "oven")
	check("legendary banquet bakes",
		Foods.station_of("legendary") == "oven")
	# Row counts: grill = grilled fish meal + grill
	# foods + grill recipes; oven = bread bait + oven
	# foods + oven recipes. Balanced equal.
	var grill_rows := 3 # grilled grey/green/blue
	var oven_rows := 1
	for tier in Foods.ORDER:
		if Foods.station_of(tier) == "grill": grill_rows += 1
		elif Foods.station_of(tier) == "oven": oven_rows += 1
	for rid in FR.ORDER:
		if FR.station_of(rid) == "grill": grill_rows += 1
		elif FR.station_of(rid) == "oven": oven_rows += 1
	check("grill and oven rows balanced",
		grill_rows == oven_rows and grill_rows >= 5,
		[grill_rows, oven_rows])
	check("pepper skewer craftable shaping",
		FR.can_craft("pepper_skewer",
			{"ember_pepper": 1, "gold_wheat": 1}, 1)
		and not FR.can_craft("pepper_skewer", {}, 0)
		and float(FR.effect("pepper_skewer")["damage"]) > 0.0)
	var stations_ok := true
	for rid in FR.ORDER:
		if FR.station_of(rid) not in ["grill", "cauldron", "oven"]:
			stations_ok = false
	check("every recipe on a real station", stations_ok)
	# Chub, not minnow (Micheal 08:12 EST): "I'm not
	# supposed to be catching minnows... the name is
	# Chub (like a river chub)."
	var Fishing = load("res://game/fishing.gd")
	check("chub in fish table titled Chub",
		Fishing.FISH.has("chub")
		and str(Fishing.FISH["chub"]["title"]) == "Chub"
		and "chub" in Fishing.ORDER)
	check("no minnow in fish table",
		not Fishing.FISH.has("minnow")
		and "minnow" not in Fishing.ORDER)
	var FishLog = load("res://game/fish_log.gd")
	var log = FishLog.new()
	log.apply_parsed({"counts": {"minnow": 3, "chub": 2}})
	check("legacy minnow log folds into chub",
		log.count("chub") == 5 and log.count("minnow") == 0,
		log.counts)
	# Fishing action icons recreated painted, no net,
	# basket, crate, or hands (eyes in round doc).
	for icon in ["set", "reel", "drag"]:
		var path := "res://assets/icons/action_%s.png" % icon
		var tex: Texture2D = load(path)
		check("fishing icon %s loads 512" % icon,
			tex != null and tex.get_width() == 512
			and tex.get_height() == 512, path)
	# Perfect cast landing a fish pays 1 ember
	# (Micheal 08:15 EST: "finally caught a fish on
	# perfect and no ember"). Full carry cast->catch
	# through the pond adapter.
	var Pond = load("res://game/fishing_pond_adapter.gd")
	var pond = Pond.new(44, {"bait_stock": {"worm": 5}})
	pond.press_use("day")
	pond.tick(525.0) # twig sweep center
	var cast: Dictionary = pond.press_use("day")
	check("perfect cast quality perfect",
		str(cast.get("quality", "")) == "perfect", cast)
	var outcome := {}
	for i in 200:
		outcome = pond.tick(100.0)
		if str(outcome.get("event", "")) == "bite":
			break
	check("perfect cast gets bite",
		str(outcome.get("event", "")) == "bite", outcome)
	pond.session.fish_id = "chub" # landable on twig
	pond.press_use("day") # set hook
	pond.set_holding(true)
	for i in 2000:
		outcome = pond.tick(50.0)
		if str(outcome.get("event", "")) in ["caught", "lost"]:
			if str(outcome.get("event", "")) == "lost" \
					and float(outcome.get("tension", 0.0)) >= 70.0:
				pass
			break
		if float(outcome.get("tension", 0.0)) >= 70.0:
			pond.set_holding(false)
		elif float(outcome.get("tension", 0.0)) <= 20.0:
			pond.set_holding(true)
	check("perfect cast lands fish",
		str(outcome.get("event", "")) == "caught", outcome)
	check("perfect catch pays one ember",
		int(outcome.get("perfect_ember", 0)) == 1
		and int(outcome.get("embers_gained", 0)) >= 1
		and str(outcome.get("quality", "")) == "perfect",
		outcome)
	# Farm layer pays it into meta embers, ding armed.
	var farm: Node = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	farm.meta.embers = 7
	farm.pond.select_rod("twig")
	farm.pond.select_bait("worm")
	farm.pond.bait_stock.add("worm", 5)
	farm._apply_pond(farm.pond.press_use("day"))
	farm._apply_pond(farm.pond.tick(525.0))
	farm._apply_pond(farm.pond.press_use("day"))
	for i in 200:
		var o: Dictionary = farm.pond.tick(100.0)
		farm._apply_pond(o)
		if str(o.get("event", "")) == "bite":
			break
	farm.pond.session.fish_id = "chub"
	farm._apply_pond(farm.pond.press_use("day"))
	farm.pond.set_holding(true)
	for i in 2000:
		var o2: Dictionary = farm.pond.tick(50.0)
		farm._apply_pond(o2)
		if str(o2.get("event", "")) in ["caught", "lost"]:
			break
		if float(o2.get("tension", 0.0)) >= 70.0:
			farm.pond.set_holding(false)
		elif float(o2.get("tension", 0.0)) <= 20.0:
			farm.pond.set_holding(true)
	check("farm perfect catch ember in meta",
		farm.meta.embers == 8, farm.meta.embers)
	check("farm perfect ember ding armed",
		farm.last_perfect_ember_sound == "gem_pickup",
		farm.last_perfect_ember_sound)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

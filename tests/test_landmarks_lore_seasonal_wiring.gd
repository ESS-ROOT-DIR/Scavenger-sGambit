extends SceneTree
## Landmarks + lore + seasonal reagents wiring pins: real main
## build, lore toast, seasonal spawn plan, reagent death drop,
## craft/use buffs, act-win sale, Act 5 arena stays clean.
## Run: godot --headless --fixed-fps 60 -s tests/test_landmarks_lore_seasonal_wiring.gd

const SeasonalAnimals := preload("res://game/seasonal_animals.gd")
const Creature := preload("res://game/creature.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.drafted_relics = []
	main._meta.kept_relic = {}
	main._meta.kept_relics_by_class = {}
	main._reset_run(false)
	main._transition_stage = -1
	main._transition_left = 0.0
	main.build_act(0)
	await physics_frame
	await physics_frame
	# Landmarks built beside the six ring structures.
	check("three landmarks built", main._landmarks.size() == 3,
		main._landmarks.size())
	check("ring structures stay six", main._structures.size() == 6,
		main._structures)
	check("anchors ring plus landmarks",
		main._structure_anchors.size() == 9,
		main._structure_anchors.size())
	var markers := 0
	for i in 3:
		if main._world.get_node_or_null("LandmarkMarker%d" % i) != null:
			markers += 1
	check("landmark markers in world", markers == 3, markers)
	var gems := 0
	for i in 3:
		if main._world.get_node_or_null("LandmarkGem%d" % i) != null:
			gems += 1
	check("landmark gems over rooflines", gems == 3, gems)
	# Lore toast: show on approach, hide away, never erase a
	# newer unrelated toast.
	main._started = true
	main._revealed = true
	main._run_over = false
	var row: Dictionary = main._landmarks[0]
	var at: Vector2 = row["position"]
	main._player.global_position = main._terrain.ground_position(
		at.x, at.y, 0.2)
	main._tick_landmark_lore()
	check("lore toast shows at landmark",
		main._toast != "" and main._toast == main._lore_toast_text,
		main._toast)
	main._update_phase(true)
	check("toast renders on toast label",
		main._toast_label.visible
		and main._toast_label.text == main._toast,
		main._toast_label.text)
	main._player.global_position = main._terrain.ground_position(
		0.0, 0.0, 0.2)
	main._tick_landmark_lore()
	check("lore toast hides away", main._toast == "", main._toast)
	main._lore_display.reset(main._landmarks)
	main._player.global_position = main._terrain.ground_position(
		at.x, at.y, 0.2)
	main._tick_landmark_lore()
	main._toast = "Unrelated newer toast"
	main._player.global_position = main._terrain.ground_position(
		0.0, 0.0, 0.2)
	main._tick_landmark_lore()
	check("hide never erases newer toast",
		main._toast == "Unrelated newer toast", main._toast)
	# Minimap sight buff widens the view radius.
	var base_radius: float = main._minimap.view_radius()
	main._reagent_buffs["sight"] = 0.25
	check("sight buff widens minimap",
		is_equal_approx(main._minimap.view_radius(), base_radius * 1.25),
		main._minimap.view_radius())
	main._reagent_buffs = SeasonalAnimals.empty_buffs()
	# Seasonal spawn plan is what actually spawned.
	var kinds := {}
	for creature in main._creatures:
		kinds[creature.kind] = int(kinds.get(creature.kind, 0)) + 1
	var plan := SeasonalAnimals.spawn_plan(main._current_season, main.act)
	var plan_ok := true
	for kind in plan:
		plan_ok = plan_ok and int(kinds.get(kind, 0)) == int(plan[kind])
	check("seasonal plan spawned " + main._current_season, plan_ok, kinds)
	var signature := {"spring": "fawn", "summer": "boar",
		"autumn": "stag", "winter": "wolf"}
	# Act 1 gating: signature beast/deer/wolf absent in
	# Act 1, present when the plan allows it.
	var sig: String = signature[main._current_season]
	check("season signature alive or act1 gated",
		(int(kinds.get(sig, 0)) > 0) == plan.has(sig), kinds)
	# Seasonal brains: prey flee, hunters hunt, scales distinct.
	var fawn = Creature.new()
	fawn.setup("fawn")
	var wolf = Creature.new()
	wolf.setup("wolf")
	check("fawn flees wolf hunts",
		fawn.brain.behaviour == "flee" and wolf.brain.behaviour == "hunt")
	check("seasonal visual scales distinct",
		Creature.visual_scale_for("fawn").x < 1.0
		and Creature.visual_scale_for("stag").y > 1.0
		and Creature.visual_scale_for("wolf").z > 1.0)
	fawn.free()
	wolf.free()
	# Death drop: stag pays venison x2, no generic meat double-pay.
	var stag = Creature.new()
	stag.setup("stag")
	main.add_child(stag)
	stag.global_position = main._terrain.ground_position(8.0, 8.0, 0.2)
	main._creatures.append(stag)
	stag.health_node.last_attacker = main._player
	var venison_before: int = main._bag.count("venison")
	var meat_before: int = main._bag.count("meat")
	main._on_creature_died(stag)
	check("stag death pays venison not generic meat",
		main._bag.count("venison") == venison_before + 2
		and main._bag.count("meat") == meat_before,
		[main._bag.count("venison"), main._bag.count("meat")])
	# Craft then use: cooked venison heals and speeds this act.
	main._bag.add(main._items["wood"], 1)
	var recipe: Resource = null
	for candidate in main._recipes:
		if str(candidate.id) == "cooked_venison":
			recipe = candidate
	main._craft_reagent_use(recipe)
	check("cooked venison crafts from reagents",
		main._bag.count("cooked_venison") == 1
		and main._bag.count("venison") == venison_before + 1,
		main._bag.count("cooked_venison"))
	main._player_health.health = main._max_health * 0.4
	var hp_before: float = main._player_health.health
	main._use_reagent_item("cooked_venison")
	check("cooked venison use heals and buffs speed",
		main._bag.count("cooked_venison") == 0
		and main._player_health.health > hp_before
		and is_equal_approx(float(main._reagent_buffs["speed"]), 0.10),
		[main._player_health.health, main._reagent_buffs])
	# Guano fertilizer banks farm fertilizer.
	main._bag.add(main._items["guano_fertilizer"], 1)
	var fertilizer_before: int = main._meta.fertilizer
	main._use_reagent_item("guano_fertilizer")
	check("guano fertilizer banks fertilizer",
		main._meta.fertilizer == fertilizer_before + 1,
		main._meta.fertilizer)
	# Act-win sale clears reagents and crafted uses.
	main._bag.add(main._items["fang"], 1)
	main._bag.add(main._items["tusk_dagger"], 1)
	main._sell_all_barehanded()
	check("act win sells reagents and crafted uses",
		main._bag.count("fang") == 0
		and main._bag.count("tusk_dagger") == 0)
	# Act 5 arena: no landmarks, no lore.
	main.build_act(4)
	await physics_frame
	check("act5 arena has no landmarks", main._landmarks.is_empty(),
		main._landmarks.size())
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

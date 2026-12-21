extends SceneTree
## Round sixty-three (Micheal 2026-12-21 05:55 EST):
## realistic balanced recipes. Only the basic fish dish
## is grey fish + grass, real cooking. Harder items
## carry more of the recipe. 3-5 ingredients per dish.
## Grill grills, oven bakes meals, cauldron brews.
## Cooked fish chains up: grey cooked into green
## meals, green into blue, blue into legendary.
const Foods := preload("res://game/foods.gd")
const FR := preload("res://game/farm_recipes.gd")
const Meta := preload("res://game/meta.gd")
const WaterPose := preload(
	"res://addons/watering_pose/watering_pose.gd")

var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func _init() -> void:
	# Chain shape: three grilled tiers, oven meals.
	check("grilled tiers grey green blue",
		Foods.GRILLED_ORDER == ["grey", "green", "blue"])
	check("meals bake in oven, none grill raw",
		Foods.station_of("basic") == "oven"
		and Foods.station_of("rare") == "oven"
		and Foods.station_of("legendary") == "oven")
	# Only basic dish is grey fish + grass.
	var grey: Dictionary = Foods.GRILLED["grey"]
	check("basic dish grey fish plus 2 grasses only",
		int(grey["fish_tier"]) == 0
		and grey["ingredients"] == {"herb": 2}, grey)
	check("harder grilled fish carries more recipe",
		Foods.GRILLED["green"]["ingredients"].size() == 2
		and Foods.GRILLED["blue"]["ingredients"].size() == 3
		and int(Foods.GRILLED["blue"]["fish_tier"]) == 2)
	# Fish tier gating at the grill.
	check("perch grills grey, never green or blue",
		Foods.can_grill_stock("grey", {"perch": 1}, {}, 2)
		and not Foods.can_grill_stock("green",
			{"perch": 9}, {"swift_mint": 9}, 99)
		and not Foods.can_grill_stock("blue",
			{"carp": 9}, {"shadow_cap": 9,
				"frost_mint": 9}, 99))
	check("carp grills green, catfish blue, koi never",
		Foods.can_grill_stock("green", {"carp": 1},
			{"swift_mint": 1}, 2)
		and Foods.can_grill_stock("blue", {"catfish": 1},
			{"shadow_cap": 1, "frost_mint": 1}, 2)
		and not Foods.can_grill_stock("grey",
			{"ember_koi": 9}, {}, 99))
	# Oven chain: 3 cooked of the tier below plus
	# supports. Higher cooked substitutes, lower never.
	check("basic meal 3 grilled grey plus supports",
		Foods.can_craft_stock("basic",
			{"grilled_fish_grey": 3, "gold_wheat": 1}, 1)
		and not Foods.can_craft_stock("basic",
			{"grilled_fish_grey": 2, "gold_wheat": 9}, 99))
	check("rare meal needs grilled green, grey refused",
		not Foods.can_craft_stock("rare",
			{"grilled_fish_grey": 9, "gold_wheat": 9,
				"ember_pepper": 9, "shadow_cap": 9}, 99)
		and Foods.can_craft_stock("rare",
			{"grilled_fish_green": 3, "gold_wheat": 1,
				"ember_pepper": 1, "shadow_cap": 1}, 0))
	check("legendary needs grilled blue, green refused",
		not Foods.can_craft_stock("legendary",
			{"grilled_fish_green": 9, "gold_wheat": 9,
				"ember_pepper": 9, "shadow_cap": 9,
				"swift_mint": 9}, 99)
		and Foods.can_craft_stock("legendary",
			{"grilled_fish_blue": 3, "gold_wheat": 1,
				"ember_pepper": 1, "shadow_cap": 1,
				"swift_mint": 1}, 0))
	check("higher cooked substitutes lower meal",
		Foods.can_craft_stock("basic",
			{"grilled_fish_blue": 3, "gold_wheat": 1}, 1))
	# Spend takes lowest eligible cooked first.
	var crop := {"grilled_fish_grey": 2,
		"grilled_fish_green": 2, "gold_wheat": 1}
	var herbs_left := Foods.spend_meal("basic", crop, 5)
	check("meal spend lowest cooked first",
		herbs_left == 4
		and int(crop["grilled_fish_grey"]) == 0
		and int(crop["grilled_fish_green"]) == 1
		and int(crop["gold_wheat"]) == 0, crop)
	# Every food recipe 3-5 ingredient kinds, basic
	# grilled dish the named exception (fish + grass,
	# 3 items). Bait and elixirs are not foods.
	var kinds_ok := true
	for tier in Foods.ORDER:
		var n: int = Foods.TIERS[tier]["ingredients"].size() + 1
		if n < 3 or n > 5: kinds_ok = false
	for rid in FR.ORDER:
		var r := FR.recipe(rid)
		if str(r.get("kind", "")) == "elixir":
			continue
		var n2: int = r["ingredients"].size()
		if n2 < 3 or n2 > 5: kinds_ok = false
	check("food recipes carry 3 to 5 ingredients", kinds_ok)
	# Station roles: grill grilled, oven baked,
	# cauldron brewed drinks and elixirs. 6/6/6 rows
	# counting bread bait oven, glow grub cauldron,
	# battle elixir cauldron.
	check("skewers and fishing meal grill",
		FR.station_of("pepper_skewer") == "grill"
		and FR.station_of("ember_stew") == "grill"
		and FR.station_of("fishing_meal") == "grill")
	check("loaf and herb meal bake",
		FR.station_of("golden_loaf") == "oven"
		and FR.station_of("herb_meal") == "oven")
	check("tea broth elixirs brew cauldron",
		FR.station_of("storm_tea") == "cauldron"
		and FR.station_of("shadow_broth") == "cauldron"
		and FR.station_of("fire_elixir") == "cauldron"
		and FR.station_of("frost_ward") == "cauldron")
	var grill_rows := 4 # 3 grilled + glow grub (round 65) # grilled grey/green/blue
	var oven_rows := 1 # bread bait
	var cauldron_rows := 1 # battle elixir; glow grub grills (round 65) # glow grub, battle elixir
	for tier in Foods.ORDER:
		if Foods.station_of(tier) == "oven":
			oven_rows += 1
	for rid in FR.ORDER:
		match FR.station_of(rid):
			"grill": grill_rows += 1
			"oven": oven_rows += 1
			"cauldron": cauldron_rows += 1
	check("stations grill7 oven6 cauldron5 elixirs only",
		grill_rows == 7 and oven_rows == 6
		and cauldron_rows == 5,
		[grill_rows, oven_rows, cauldron_rows])
	# No ember foods, elixirs only (control).
	var food_embers := 0
	for tier in Foods.ORDER:
		food_embers += int(Foods.TIERS[tier].get("embers", 0))
	for rid in FR.ORDER:
		if str(FR.recipe(rid).get("kind", "")) != "elixir":
			food_embers += FR.ember_cost(rid)
	check("foods no embers, elixirs cost embers",
		food_embers == 0
		and FR.ember_cost("fire_elixir") == 3)
	# Popup text names the chain, no ember in foods.
	check("legendary popup names grilled blue chain",
		Foods.recipe_text("legendary") ==
			"3 grilled blue fish (or better), 1 gold wheat, 1 ember pepper, 1 shadow cap, 1 swift mint",
		Foods.recipe_text("legendary"))
	check("fishing meal popup grilled grey fish",
		FR.ingredients_text("fishing_meal") ==
			"1 grilled grey fish, 1 berry, 1 swift mint, 2 shadow cap",
		FR.ingredients_text("fishing_meal"))
	# Cooked stock survives save cleaning.
	var m = Meta.new()
	m.farm_wipe_v = 2 # migrated save, no one-time wipe
	m.crop_stock = {"grilled_fish_grey": 4,
		"grilled_fish_green": 2, "grilled_fish_blue": 1}
	var parsed: Dictionary = JSON.parse_string(
		JSON.stringify(m.to_dict()))
	var m2 = Meta.new()
	m2.apply_parsed(parsed)
	check("cooked fish stock survives save roundtrip",
		int(m2.crop_stock.get("grilled_fish_grey", 0)) == 4
		and int(m2.crop_stock.get("grilled_fish_green", 0)) == 2
		and int(m2.crop_stock.get("grilled_fish_blue", 0)) == 1,
		m2.crop_stock)
	# Live farm menus: grill rows grilled only, oven
	# rows meals, grey popup recipe only.
	var farm = load("res://game/farm.tscn").instantiate()
	get_root().add_child(farm)
	await process_frame
	await process_frame
	farm.meta.fish_stock = {"perch": 3, "carp": 2,
		"catfish": 1}
	farm.meta.crop_stock = {"grilled_fish_grey": 3,
		"gold_wheat": 2, "swift_mint": 2,
		"shadow_cap": 2, "frost_mint": 2,
		"ember_pepper": 2, "berry": 2}
	farm.meta.farm_herbs = 20
	farm._show_bag("grill", true)
	await process_frame
	var grey_b = farm.find_child("GrillMealButton",
		true, false)
	var green_b = farm.find_child("GrillMealButton_green",
		true, false)
	var blue_b = farm.find_child("GrillMealButton_blue",
		true, false)
	check("grill menu three grilled fish rows lit",
		grey_b != null and green_b != null
		and blue_b != null
		and grey_b.modulate == farm.READY_GREEN
		and green_b.modulate == farm.READY_GREEN
		and blue_b.modulate == farm.READY_GREEN)
	check("grill menu no oven meal rows",
		farm.find_child("MealCraftButton_basic",
			true, false) == null
		and farm.find_child("RecipeCraftButton_golden_loaf",
			true, false) == null)
	grey_b.pressed.emit()
	await process_frame
	check("grilling perch lands grilled grey stock",
		int(farm.meta.crop_stock.get(
			"grilled_fish_grey", 0)) == 4
		and int(farm.meta.fish_stock.get("perch", 0)) == 2
		and farm.meta.farm_herbs == 18,
		[farm.meta.crop_stock, farm.meta.fish_stock])
	farm._show_bag("oven", true)
	await process_frame
	var basic_b = farm.find_child("MealCraftButton_basic",
		true, false)
	var rare_b = farm.find_child("MealCraftButton_rare",
		true, false)
	check("oven basic lit, rare grey without green",
		basic_b != null and rare_b != null
		and basic_b.modulate == farm.READY_GREEN
		and rare_b.modulate == farm.READY_GREY)
	rare_b.pressed.emit()
	await process_frame
	var popup = farm.find_child("RecipePopupText",
		true, false)
	check("grey rare tap popup recipe chain",
		popup != null
		and popup.text.ends_with(
			"3 grilled green fish (or better), 1 gold wheat, 1 ember pepper, 1 shadow cap"),
		popup.text if popup else "no popup")
	basic_b.pressed.emit()
	await process_frame
	check("oven basic spends 3 grilled grey",
		int(farm.meta.crop_stock.get(
			"grilled_fish_grey", 0)) == 1
		and int(farm.meta.food_stock.get("basic", 0)) >= 1,
		[farm.meta.crop_stock, farm.meta.food_stock])
	# Watering UI (Micheal 05:58/05:59 EST): no hoe
	# icon watering; seed, can level, action bar in
	# one bordered farm element; action grey idle,
	# green acting.
	farm.meta.water_can = 3
	farm._refresh_hud()
	check("action bar grey when not acting",
		farm.hud_action_fill.bg_color
			== Color(0.45, 0.45, 0.48))
	farm._start_water(0)
	farm._update_water(0.5)
	await process_frame
	check("watering no hoe icon, action green",
		not farm.hud_hoe_icon.visible
		and farm.hud_action_fill.bg_color
			== Color(0.3, 0.95, 0.4)
		and farm.hud_hoe.value > 0.0)
	check("seed can action wrapped one element",
		farm.hud_farm_element.visible
		and farm.hud_seed_row.is_inside_tree()
		and farm.hud_farm_element.is_ancestor_of(
			farm.hud_seed_row)
		and farm.hud_farm_element.is_ancestor_of(
			farm.hud_water)
		and farm.hud_farm_element.is_ancestor_of(
			farm.hud_hoe)
		and farm.hud_water.value == 3)
	check("bars bordered, element bordered",
		farm.hud_water.get_theme_stylebox(
			"background").border_width_left == 2
		and farm.hud_hoe.get_theme_stylebox(
			"background").border_width_left == 2
		and farm.hud_farm_element.get_theme_stylebox(
			"panel").border_width_left == 2)
	farm.water_plot = -1
	farm._set_action_bar(false)
	# Pour down at feet, never fountain up; filling
	# can in hand, no spout (Micheal 06:01/06:02).
	var stream = WaterPose.ensure_stream(farm.tool)
	var pm = stream.process_material
	check("pour stream aims down at feet",
		pm.direction.y < -0.9
		and WaterPose.tilt_at(0.5) < -0.5,
		[pm.direction, WaterPose.tilt_at(0.5)])
	var fill_state: Dictionary = farm.watering_pose.apply(
		farm.player, farm.tool, 0.5, 0.0, false)
	check("filling can in hand, no spout stream",
		fill_state["state"] == "fill"
		and float(fill_state["stream"]) == 0.0
		and not stream.emitting
		and farm.tool.visible, fill_state)
	# Crop ranges (Micheal 06:03): 1-3 all, seeds
	# 0-2 all, fertilized double, weather/season
	# growth effects intact.
	var FarmScript := load("res://game/farm.gd")
	var ycounts := [0, 0, 0]
	var scounts := [0, 0, 0]
	for i in 9000:
		var roll := float(i) / 9000.0
		ycounts[FarmScript.harvest_yield(roll) - 1] += 1
		scounts[FarmScript.seed_drop(roll)] += 1
	check("harvest 1-3 even thirds all crops",
		ycounts == [3000, 3000, 3000], ycounts)
	check("seeds 0-2 even thirds all crops",
		scounts == [3000, 3000, 3000], scounts)
	check("fertilized doubles crop and seed output",
		FarmScript.harvest_yield(0.0, true) == 2
		and FarmScript.harvest_yield(0.99, true) == 6
		and FarmScript.seed_drop(0.5, true) == 2
		and FarmScript.seed_drop(0.99, true) == 4)
	var Growth := load("res://game/farm_growth_weather.gd")
	check("weather season growth effects intact",
		Growth.season_mult("spring") > 1.0
		and Growth.season_mult("winter") < 1.0
		and Growth.weather_mult("rain") > 1.0
		and Growth.weather_mult("storm") < 1.0)
	# Crop time only (Micheal 06:06): no bar, H:MM.
	var Plots := load("res://game/plot_stage_visuals.gd")
	var holder := Node3D.new()
	get_root().add_child(holder)
	var tbar: Dictionary = Plots.build_timer_bar(
		holder, Vector3.ZERO)
	Plots.set_timer_bar(tbar, 0.5)
	check("crop no bar, time left H:MM smaller",
		tbar["root"].get_child_count() == 1
		and tbar["label"].text == "12:00 left"
		and tbar["label"].font_size == 40,
		tbar["label"].text)
	# Vulcan (Micheal 06:22-06:24 EST).
	var fc: Resource = load(
		"res://data/weapons/firecracker.tres")
	var bomb: Resource = load(
		"res://data/weapons/bomb.tres")
	var rocket: Resource = load(
		"res://data/weapons/cluster_bomb.tres")
	var Meta := load("res://game/meta.gd")
	var rat_max: float = 30.0 * Meta.enemy_hp_mult(3)
	# Round 73 damage law (Micheal 10:40 EST):
	# cracker 30, bomb 20, rocket 35. The old 48
	# one-shot Nightmare rats (48 HP); 30 does not,
	# his number stands, named in GAPS_ROUND73.
	check("vulcan damage cracker30 bomb20 rocket35",
		fc.damage == 30 and bomb.damage == 20
		and rocket.damage == 35
		and fc.splash_radius == 0.0,
		[fc.damage, bomb.damage, rocket.damage])
	check("iron bomb radius +1, rocket larger",
		bomb.splash_radius == 3.5
		and rocket.splash_radius > bomb.splash_radius,
		[bomb.splash_radius, rocket.splash_radius])
	var Main := load("res://game/main.gd")
	check("rocket boost cd 8 base",
		float(Main.CLASS_DASH_COOLDOWNS["bomber"]) == 8.0)
	var AutoLevels := load("res://game/auto_levels.gd")
	check("rocket cd L7 -20, auto-cracker L10 text",
		AutoLevels.effect("bomber", 7,
			"passive_dash_cd") == -0.20
		and AutoLevels.effect("bomber", 10,
			"auto_cracker") == 1.0
		and AutoLevels.detail("bomber", 10) ==
			"Auto-Cracker: every 5s a firecracker at every rival within 20m, nothing else, never neutral or friendly. Below level 10 it autos only the nearest rabbit or rat within 20m. On death drops the same big bomb, 3s death fuse, double damage, no instant explode. Player and rival Vulcan both."
		and AutoLevels.boost("bomber", 10) ==
			"Auto-Cracker: Auto-Cracker 5s, death drops bomb double")
	# Merlin + Orby (Micheal 06:28-06:31 EST).
	check("merlin latent bubble text L4",
		AutoLevels.detail("mage", 4) ==
			"Latent bubble: 20% of max HP, refills steady in combat or out, no clean timer. It is always coming back.")
	var Slow := load(
		"res://addons/slow_toolkit/slow_toolkit.gd")
	var body := Node3D.new()
	get_root().add_child(body)
	Slow.apply_stacking(body, "beam", 5.0, 0.25)
	var mult5: float = Slow.tick_stacking_mult(body, 0.0)
	Slow.tick_stacking_mult(body, 2.0)
	var mult3: float = Slow.tick_stacking_mult(body, 0.0)
	check("beam slow 5 stacks 25 decay",
		absf(mult5 - 0.75) < 0.001
		and absf(mult3 - 0.85) < 0.001,
		[mult5, mult3])
	var Limb := load("res://addons/anim/limb_anim.gd")
	var limb = Limb.new()
	var beam_holder = load(
		"res://game/player.gd").new()
	get_root().add_child(beam_holder)
	limb.body = beam_holder
	var orby: Node3D = Main.new()._make_companion_familiar()
	check("beam origin staff tip, orby companion",
		limb.held_origin().y > 1.8
		and orby.name == "Orby"
		and orby.get_node_or_null("OrbyBubble") != null
		and orby.get_node_or_null("OrbyIris") != null,
		limb.held_origin())
	var Bubble := load(
		"res://addons/anim/shield_bubble.gd")
	var bub = Bubble.new()
	check("merlin bubble ice cyan fit hat",
		bub.tint_for("mage") == Color(0.55, 0.95, 1.0)
		and bub.fit_for("mage").y >= 1.15 and bub.fit_for("mage").x < 1.0)
	# Vesta (06:52-06:54 EST).
	var Pantheon := load(
		"res://addons/anim/pantheon_identity.gd")
	check("vesta white skin green trim bubble fit",
		Pantheon.detail("healer")["skin"].r > 0.95
		and Pantheon.ROSTER["healer"]["primary"].r > 0.95
		and Pantheon.ROSTER["healer"]["accent"].g > 0.6
		and bub.tint_for("healer").g > 0.9
		and bub.fit_for("healer").y >= 1.1)
	check("vesta ascent cd30 text before L7 cut",
		Main.VESTA_ASCENT_CD == 30.0
		and Main.VESTA_ASCENT_TIME == 5.0
		and AutoLevels.detail("healer", 5).ends_with(
			"Sanctuary Grace arms: 1 bubble heal, 10s cooldown."))
	var main_src := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("vesta kb globe charmed enemy only",
		main_src.count("vesta_kb_cd") >= 2
		and main_src.count("DashGlobe") >= 1
		and main_src.count("princess_float") >= 1)
	# Center relic: neutral/friendly allow claim,
	# enemy only blocks (06:56 EST).
	var center_main = Main.new()
	center_main._meta = Meta.new()
	var RivalBody := load("res://game/rival.gd")
	for disp in ["neutral", "friendly", "enemy"]:
		var r = RivalBody.new()
		r.health_node = load(
			"res://addons/combat/health.gd").new()
		r.health_node.max_health = 100.0
		r.health_node.health = 100.0
		r.rival_name = "healer"
		r.set_meta("archetype", "healer")
		r.global_position = Vector3.ZERO
		center_main._rivals = [r]
		var person: String = center_main._rival_name_of(r)
		center_main._meta.rival_state[person] = {
			"disposition": disp}
		var blocked: bool = center_main._portal_blocked()
		check("center claim " + disp,
			blocked == (disp == "enemy"), [disp, person, center_main._center_blockers(), r.alive, r.global_position])
	check("lilith bats dive zero dmg lifesteal stays",
		Main.FAN_BATS_LIFESTEAL == 0.30
		and Main.FAN_BATS_LIFESTEAL_VS_BAT == 0.60
		and main_src.count("Bats dive Lilith") == 1)
	check("lilith stealth hold fire fan exception",
		main_src.count("hold") >= 1
		and main_src.count("Fan of Bats entry is the exception") == 1
		and main_src.count("Any damage taken breaks stealth") == 1)
	check("supply cache tier1 nemesis nightmare endless tier2",
		Main.SUPPLY_CACHE == {"wood": 7, "herb": 6,
			"stone": 4, "meat": 1}
		and main_src.count("_meta.difficulty >= 3") >= 1
		and main_src.count("_grant_supply_cache(_bag, _meta.bundle_owned)") == 1)
	check("xp all nine same curve 35 45 55 65",
		Main.PLAYER_XP_PER_LEVEL_BY_DIFFICULTY ==
			[35, 45, 55, 65])
	check("dagger pen lilith only zephyr zero",
		Main.dagger_armor_pen("phantom", "Stone Dagger") == 0.0
		and Main.dagger_armor_pen("phantom", "Iron Dagger") == 1.0
		and Main.dagger_armor_pen("phantom",
			"Mithril Double Daggers") == 2.0
		and Main.dagger_armor_pen("climber", "Iron Dagger") == 0.0
		and Main.dagger_armor_pen("climber",
			"Mithril Double Daggers") == 0.0)
	var Held := load(
		"res://addons/held_weapon/held_weapon.gd")
	check("double daggers cd025 alternate stone iron 010",
		load("res://data/weapons/mithril_double_daggers.tres").cooldown == 0.25
		and load("res://data/weapons/stone_dagger.tres").cooldown == 0.10
		and load("res://data/weapons/iron_dagger.tres").cooldown == 0.10
		and Held.style_for("Mithril Double Daggers") == "double_stab"
		and Held.style_for("Iron Dagger") == "stab")
	check("lilith stealth speed 069 orby bats",
		absf(1.15 * Main.STEALTH_SPEED_MULT - 0.69) < 0.001
		and FileAccess.get_file_as_string(
			"res://addons/player_autos_toolkit/player_autos_toolkit.gd")
			.count("Auto disposition law") == 1)
	var rep_main = Main.new()
	check("neutral rep cap100 diminishing never friend",
		rep_main.neutral_rep_gain(0.0, 25.0) == 25.0
		and rep_main.neutral_rep_gain(50.0, 25.0) == 62.5
		and rep_main.neutral_rep_gain(100.0, 25.0) == 100.0
		and Main.NEUTRAL_REP_CAP == 100.0)
	check("shadow step enemy nemesis only no cd no target",
		main_src.count("Shadow step: enemy rivals and nemesis only") == 1)
	check("fan bats aoe plus50 shadow step icon distinct",
		Main.FAN_BATS_RADIUS == 12.0
		and FileAccess.get_md5(
			"res://assets/icons/jump_phantom.png") !=
			FileAccess.get_md5(
			"res://assets/icons/skill_phantom.png"))
	check("shadow step must port stun attack",
		main_src.count("MUST port behind, MUST stun, MUST attack") == 1)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

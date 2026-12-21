extends SceneTree
## Round sixty-five (Micheal 2026-12-21 07:33 EST):
## glow grub recipe doesn't belong in cauldron, only
## elixirs. Grasses not needed for elixirs. All
## elixirs need embers scaled 1-4 common to
## legendary, real proper ingredients scaled by act:
## Act 2 drops uncommon, Act 3 rare, Act 4 legendary.
const FR := preload("res://game/farm_recipes.gd")
const Meta := preload("res://game/meta.gd")
const Drops := preload("res://game/resource_drops.gd")
const Main := preload("res://game/main.gd")
const Autos := preload(
	"res://addons/player_autos_toolkit/player_autos_toolkit.gd")

var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func _init() -> void:
	# Cauldron rows are elixirs only: every recipe
	# stationed there is kind elixir, tea and broth
	# included. Glow grub is not a cauldron recipe.
	var cauldron_elixirs := true
	var cauldron_count := 0
	for rid in FR.ORDER:
		if FR.station_of(rid) == "cauldron":
			cauldron_count += 1
			if str(FR.recipe(rid).get("kind", "")) \
					!= "elixir":
				cauldron_elixirs = false
	check("cauldron recipes elixirs only",
		cauldron_elixirs and cauldron_count == 4,
		cauldron_count)
	# No grasses in any elixir: herb is grasses.
	var no_grass := true
	for rid in FR.ORDER:
		var r := FR.recipe(rid)
		if str(r.get("kind", "")) == "elixir" \
				and r["ingredients"].has("herb"):
			no_grass = false
	check("no grasses in elixirs", no_grass)
	check("battle elixir no grasses either",
		not FR.BATTLE_INGREDIENTS.has("herb"),
		FR.BATTLE_INGREDIENTS)
	# Embers 1-4 by rarity, common to legendary.
	check("ember ladder 1 2 3 4",
		FR.ELIXIR_EMBERS == {"common": 1,
			"uncommon": 2, "rare": 3,
			"legendary": 4}, FR.ELIXIR_EMBERS)
	check("battle common 1 ember",
		FR.BATTLE_TIER == "common"
		and FR.tier_ember_cost(FR.BATTLE_TIER) == 1)
	check("storm uncommon 2 embers",
		FR.recipe("storm_tea")["tier"] == "uncommon"
		and FR.ember_cost("storm_tea") == 2)
	check("shadow and fire rare 3 embers",
		FR.recipe("shadow_broth")["tier"] == "rare"
		and FR.recipe("fire_elixir")["tier"] == "rare"
		and FR.ember_cost("shadow_broth") == 3
		and FR.ember_cost("fire_elixir") == 3)
	check("frost legendary 4 embers",
		FR.recipe("frost_ward")["tier"] == "legendary"
		and FR.ember_cost("frost_ward") == 4)
	# Act-scaled real ingredients: common Act 1
	# berry/spice, uncommon Act 2 ironwood mushroom,
	# rare Act 3 ember pepper / shadow cap, legendary
	# Act 4 frost mint. Tier act gates named in data.
	check("tier act gates 1 2 3 4",
		FR.ELIXIR_TIER_ACT == {"common": 1,
			"uncommon": 2, "rare": 3,
			"legendary": 4}, FR.ELIXIR_TIER_ACT)
	check("common battle berry and spice",
		FR.BATTLE_INGREDIENTS == {"berry": 2,
			"spice": 1}, FR.BATTLE_INGREDIENTS)
	check("uncommon storm mushroom act2 drop",
		int(FR.recipe("storm_tea")["ingredients"]
			.get("mushroom", 0)) >= 1,
		FR.recipe("storm_tea")["ingredients"])
	check("rare fire ember pepper act3",
		int(FR.recipe("fire_elixir")["ingredients"]
			.get("ember_pepper", 0)) >= 1)
	check("legendary frost mint act4",
		int(FR.recipe("frost_ward")["ingredients"]
			.get("frost_mint", 0)) >= 1)
	# Mushroom is a real drop: ironwood table carries
	# it, and it survives save cleaning in crop stock.
	var mushroom_drop := false
	for row in Drops.DROPS["ironwood"]:
		if str(row["id"]) == "mushroom":
			mushroom_drop = true
	check("mushroom drops from ironwood", mushroom_drop)
	var m = Meta.new()
	m.farm_wipe_v = 2
	m.crop_stock = {"mushroom": 3, "spice": 2}
	var m2 = Meta.new()
	m2.apply_parsed(JSON.parse_string(
		JSON.stringify(m.to_dict())))
	check("mushroom and spice survive save",
		int(m2.crop_stock.get("mushroom", 0)) == 3
		and int(m2.crop_stock.get("spice", 0)) == 2,
		m2.crop_stock)
	# Craft gates read embers at the new scale: 1
	# ember brews nothing rare, 3 does with stock.
	var rich := {"ember_pepper": 9, "shadow_cap": 9,
		"spice": 9, "swift_mint": 9, "mushroom": 9,
		"frost_mint": 9}
	check("rare refuses at 2 embers, brews at 3",
		not FR.can_craft("fire_elixir", rich, 0, 2)
		and FR.can_craft("fire_elixir", rich, 0, 3))
	check("legendary refuses at 3, brews at 4",
		not FR.can_craft("frost_ward", rich, 0, 3)
		and FR.can_craft("frost_ward", rich, 0, 4))
	# Foods still cost no embers (control), elixir
	# duration 60 min for converted tea/broth.
	check("foods no embers control",
		FR.ember_cost("herb_meal") == 0
		and FR.ember_cost("fishing_meal") == 0)
	check("tea broth now 60 min elixirs",
		FR.duration_sec(false, "storm_tea") == 3600
		and FR.duration_sec(false, "shadow_broth")
			== 3600)
	# Popup text: embers named, grasses never.
	check("frost popup names 4 embers no grasses",
		FR.ingredients_text("frost_ward").find(
			"4 embers") >= 0
		and FR.ingredients_text("frost_ward").find(
			"grasses") < 0,
		FR.ingredients_text("frost_ward"))
	# Basic meal (Micheal 07:36): 3 grilled fish and
	# supports owned must light green and craft in
	# the real oven panel, spend exact.
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	farm.meta.crop_stock = {"grilled_fish_grey": 3,
		"gold_wheat": 1}
	farm.meta.farm_herbs = 1
	farm.meta.food_items = []
	farm._show_bag("oven", true)
	await process_frame
	var basic_b: Button = farm.bag_panel.find_child(
		"MealCraftButton_basic", true, false)
	check("basic meal row exists oven", basic_b != null)
	check("basic meal ready-light green owned",
		basic_b != null
		and basic_b.modulate == farm.READY_GREEN,
		basic_b.modulate if basic_b else "none")
	if basic_b:
		basic_b.pressed.emit()
		await process_frame
	check("basic meal crafts and spends exact",
		int(farm.meta.crop_stock.get(
			"grilled_fish_grey", 0)) == 0
		and int(farm.meta.crop_stock.get(
			"gold_wheat", 0)) == 0
		and farm.meta.farm_herbs == 0
		and farm.meta.food_items.size() == 1,
		[farm.meta.crop_stock, farm.meta.farm_herbs,
			farm.meta.food_items.size()])
	farm.queue_free()
	# Legacy stock: pre-chain grilled dinners live in
	# meta.meals; they must fold into grilled grey so
	# the oven gate can spend them (Micheal 07:36).
	var lm = Meta.new()
	lm.farm_wipe_v = 2
	lm.meals = 3
	lm.crop_stock = {"gold_wheat": 1}
	lm.farm_herbs = 1
	var lm2 = Meta.new()
	lm2.apply_parsed(JSON.parse_string(
		JSON.stringify(lm.to_dict())))
	check("legacy meals fold into grilled grey",
		int(lm2.crop_stock.get(
			"grilled_fish_grey", 0)) == 3
		and lm2.meals == 0,
		[lm2.crop_stock, lm2.meals])
	# Orby (Micheal 07:39): enemy/nemesis rivals and
	# creatures only, neutral/friendly spared.
	for disp in ["enemy", "nemesis", "neutral",
			"friendly"]:
		var rival := Node3D.new()
		rival.set_meta("rival_name", "Iris")
		rival.set_meta("disposition", disp)
		check("auto disposition " + disp,
			Autos.auto_may_hit(rival, {})
				== (disp in ["enemy", "nemesis"]))
		rival.free()
	var bat := Node3D.new()
	check("auto may hit creatures bats",
		Autos.auto_may_hit(bat, {}))
	bat.free()
	var provoked_neutral := Node3D.new()
	provoked_neutral.set_meta("rival_name", "Iris")
	provoked_neutral.set_meta("disposition", "neutral")
	provoked_neutral.set_meta("neutral_provoked", true)
	check("auto may hit provoked neutral",
		Autos.auto_may_hit(provoked_neutral, {}))
	provoked_neutral.free()
	var provoked_friend := Node3D.new()
	provoked_friend.set_meta("rival_name", "Iris")
	provoked_friend.set_meta("disposition", "friendly")
	provoked_friend.set_meta("neutral_provoked", true)
	check("auto never hits friendly even provoked",
		not Autos.auto_may_hit(provoked_friend, {}))
	provoked_friend.free()
	check("orby talk cooldown 30s big only",
		Main.ORBY_TALK_COOLDOWN == 30.0)
	# Companions trio (Micheal 07:47-07:49).
	var Comp = load("res://addons/companions/companions.gd")
	check("trio final orby pet sprite",
		Comp.KINDS == ["orby", "pet", "sprite"])
	check("pet stun 2 icd 10 no damage",
		Comp.PET_STUN == 2.0 and Comp.PET_ICD == 10.0
		and not Comp.deals_damage("pet"))
	check("sprite always heal5pct shieldcap10pct cd10",
		Comp.SPRITE_HEAL_FRAC == 0.05
		and Comp.SPRITE_BUBBLE_FRAC == 0.10
		and Comp.SPRITE_SHIELD_CAP_FRAC == 0.10
		and Comp.SPRITE_CD == 10.0
		and not Comp.deals_damage("sprite"))
	check("only orby damages",
		Comp.deals_damage("orby"))
	check("pet growl script low chirp",
		Comp.line("pet", "danger", 0).to_lower().find("grrr") >= 0
		and Comp.chirp("pet", "danger")[0][0] < 300.0)
	check("sprite chime script high notes",
		Comp.line("sprite", "act", 0).find("♪") >= 0
		and Comp.chirp("sprite", "act")[0][0] > 2000.0)
	check("orby beep boop script",
		Comp.line("orby", "act", 0).to_lower().find("beep") >= 0)
	check("talk restrained no routine",
		Comp.TALK_COOLDOWN == 30.0
		and Comp.line("orby", "routine", 0) == "")
	var meta2 = Meta.new()
	meta2.companion_choice = "pet"
	var meta3 = Meta.new()
	meta3.apply_parsed(meta2.to_dict())
	check("companion choice persists",
		meta3.companion_choice == "pet",
		meta3.companion_choice)
	check("orby shoots 20pct faster",
		Comp.ORBY_SHOT_PERIOD == 0.8)
	check("merlin melee kb 8m icd",
		Main.MERLIN_KB_DIST == 8.0
		and Main.MERLIN_KB_CD > 0.0)
	check("vesta ascent 5s invulnerable gold below",
		Main.VESTA_ASCENT_TIME == 5.0)
	check("cards complete trio",
		Comp.CARDS.size() == 3
		and Comp.CARDS["pet"]["role"] == "Guard"
		and Comp.CARDS["sprite"]["role"] == "Mend")
	print("round65: %d PASS, %d FAIL" % [
		45 - failures, failures])
	quit(1 if failures > 0 else 0)

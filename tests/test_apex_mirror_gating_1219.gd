extends SceneTree
## Apex removal, mirror nemesis, act gating, wolves/bats,
## wolf fur permanent legendary, gear affixes (Micheal
## 2026-12-19). Food affixes are a different system.
const GearAffixes := preload("res://game/gear_affixes.gd")
const ActGating := preload("res://game/act_gating.gd")
const Mirror := preload("res://game/mirror_nemesis.gd")
const Legendary := preload("res://game/permanent_legendary.gd")
const MatchLoops := preload("res://game/match_loops.gd")
const Seasonal := preload("res://game/seasonal_animals.gd")
const NemesisAct5 := preload("res://game/nemesis_act5.gd")
const Meta := preload("res://game/meta.gd")
const RivalState := preload("res://game/rival_state.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1219
	# Apex gone: Act 4 clear offers nemesis, no champion.
	check("act4 clear offers extract face nemesis",
		NemesisAct5.offer({"act4_cleared": true, "act": 3})["offered"]
		and not NemesisAct5.offer(
			{"act4_cleared": false, "act": 3})["offered"])
	var main_src := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("no apex champion body in main",
		'champ.rival_name = "Apex Champion"' not in main_src
		and "Defeat the Apex Champion" not in main_src)
	# Gear affixes: grey none, green defense, purple
	# offense, legendary one synergy. Food pool untouched.
	check("grey relic no affix",
		GearAffixes.roll_affix(rng, "grey")["affix_id"] == "")
	var green := GearAffixes.roll_affix(rng, "green")
	check("green affix defense only",
		green["kind"] == "defense"
		and GearAffixes.DEFENSE.has(green["affix_id"]))
	var purple := GearAffixes.roll_affix(rng, "purple")
	check("purple affix offense only",
		purple["kind"] == "offense"
		and GearAffixes.OFFENSE.has(purple["affix_id"]))
	var legendary := GearAffixes.roll_affix(rng, "legendary")
	check("legendary one synergy affix",
		legendary["kind"] == "synergy"
		and str(legendary["tag"]) != "")
	check("uncommon affix pick validated",
		GearAffixes.pick_affix("green", "of_the_bulwark")["ok"]
		and not GearAffixes.pick_affix("green", "of_ruin")["ok"])
	check("luck bends rarity off grey",
		GearAffixes.BASE_WEIGHTS["grey"] > 50.0)
	var food_src := FileAccess.get_file_as_string(
		"res://game/farm_recipes.gd")
	check("food affixes different system",
		"of_the_bulwark" not in food_src
		and "GearAffixes" not in food_src)
	# Act gating.
	check("act1 no beasts iron ironwood gold chests",
		not ActGating.creature_allowed("beast", 0)
		and not ActGating.node_allowed("iron", 0)
		and not ActGating.node_allowed("gold", 0)
		and ActGating.max_tier(0) == 1
		and not ActGating.chests_allowed(0)
		and MatchLoops.gold_chance(0, 3) == 0.0
		and MatchLoops.iron_chance(0) == 0.0
		and MatchLoops.tier2_chance(0) == 0.0)
	check("act3 deer rats poison boar act4",
		ActGating.creature_allowed("stag", 2)
		and not ActGating.creature_allowed("boar", 2)
		and ActGating.creature_allowed("boar", 3)
		and ActGating.creature_allowed("rat", 2)
		and ActGating.poison_allowed(2)
		and not ActGating.creature_allowed("rat", 1)
		and not ActGating.poison_allowed(1))
	var plan1 := Seasonal.spawn_plan("winter", 0)
	check("act1 spawn plan rabbits and bat floor",
		plan1.keys() == ["rabbit", "bat"]
		and int(plan1["bat"]) == ActGating.BAT_FLOOR, plan1)
	var plan_nem := ActGating.gate_spawn_plan(
		{"rabbit": 6, "wolf": 1, "bat": 5}, 4, rng)
	check("wolves pack nemesis only bats every act",
		int(plan_nem["wolf"]) >= ActGating.WOLF_PACK_MIN
		and int(plan_nem["wolf"]) <= ActGating.WOLF_PACK_MAX
		and int(plan_nem["bat"]) == 5 + ActGating.BAT_NEMESIS_EXTRA
		and not ActGating.creature_allowed("wolf", 3)
		and ActGating.creature_allowed("bat", 0)
		and ActGating.creature_allowed("bat", 3)
		and int(ActGating.gate_spawn_plan({}, 0)["bat"])
			== ActGating.BAT_FLOOR
		and int(ActGating.gate_spawn_plan(
			{"bat": 2, "wolf": 9}, 2)["bat"]) == ActGating.BAT_FLOOR
		and not ActGating.gate_spawn_plan(
			{"wolf": 9}, 2).has("wolf")
		and int(ActGating.gate_spawn_plan({}, 4, rng)["bat"])
			== ActGating.BAT_FLOOR + ActGating.BAT_NEMESIS_EXTRA)
	# Mirror nemesis until prestige, weekly after.
	var state := {"Iris": {"disposition": "enemy",
			"damage_to_player": 10},
		"Vex": {"disposition": "nemesis",
			"damage_to_player": 50}}
	var board := {"Act 4": {"rivals": {
		"climber": {"taken": 80.0, "kills": 1},
		"shield": {"taken": 20.0, "kills": 0}}}}
	var vessel := {"name": "Farmhand"}
	var ident := Mirror.identity(0, state,
		{"Iris": "shield", "Vex": "climber"}, board,
		"shield", vessel, {})
	check("first nemesis mirror farm skin worst archetype",
		ident["mirror"] and ident["name"] == "Mirror"
		and ident["archetype"] == "climber"
		and ident["vessel"]["name"] == "Farmhand"
		and not ident["weekly_reroll"])
	var fallback := Mirror.worst_enemy_archetype({}, {}, {},
		"shield", {"mage": {"damage": 500.0},
			"shield": {"damage": 100.0}})
	check("scoreboard fallback player damage class",
		fallback["archetype"] == "mage"
		and fallback["source"] == "player_damage_class")
	var weekly := Mirror.identity(1, state,
		{"Iris": "shield", "Vex": "climber"}, board,
		"shield", vessel, {})
	check("weekly nemesis after prestige",
		not weekly["mirror"] and weekly["name"] == "Vex"
		and weekly["weekly_reroll"])
	var demoted := RivalState.demote_nemesis(
		{"Vex": {"disposition": "nemesis"}})
	check("no named nemesis before prestige",
		demoted["Vex"]["disposition"] == "enemy")
	# Permanent legendary per owned class, Armory, costs.
	var wallet := {"wolf_fur": 9, "jewels": 100, "gold": 9000,
		"shards": 900, "armory": true,
		"owned_classes": ["shield"], "forged": {}}
	var forged := Legendary.forge(wallet, "shield", "armor", rng)
	check("legendary armor forge fur jewels gold shards",
		forged["ok"] and int(forged["cost"]["wolf_fur"]) > 0
		and int(forged["cost"]["jewels"]) > 0
		and int(forged["cost"]["gold"]) > 0
		and int(forged["cost"]["shards"]) > 0
		and GearAffixes.SYNERGY.has(
			forged["piece"]["affix_id"]))
	check("legendary per owned class only",
		not Legendary.can_forge(wallet, "mage", "armor")["ok"]
		and not Legendary.can_forge(
			wallet.merged({"armory": false}, true),
			"shield", "weapon")["ok"])
	var effects := Legendary.piece_effects(forged["piece"])
	check("legendary armor top tier effects real",
		float(effects.get("armor", 0.0)) >= 3.0)
	# Meta forge debits once, save/wipe clean.
	var meta = Meta.new()
	meta.unlocks = ["armory"]
	meta.wolf_fur = 9
	meta.gems = 100
	meta.gold = 9000
	meta.shards = 900
	var result: Dictionary = meta.forge_legendary(
		"shield", "weapon", ["shield"], rng)
	check("meta forge debits and stores piece",
		result["ok"] and meta.wolf_fur == 7
		and meta.legendary_gear["shield"].has("weapon")
		and float(meta.legendary_effects("shield").get(
			"damage", 0.0)) >= 0.15)
	var again: Dictionary = meta.forge_legendary(
		"shield", "weapon", ["shield"], rng)
	check("legendary forge once per class slot",
		not again["ok"] and meta.wolf_fur == 7)
	meta.wipe(4242, false)
	check("new game wipes fur legendary affixes",
		meta.wolf_fur == 0 and meta.legendary_gear.is_empty()
		and meta.relic_affixes.is_empty())
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

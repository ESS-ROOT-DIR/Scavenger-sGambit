extends SceneTree
## Overnight round sixteen (2026-12-19): save tamper
## cleaning + dormant dead preloads. apply_parsed raw
## int()s crashed on wrong-typed fields and uncleaned
## containers (farm_plots, stocks, mail, loadout) rode
## into typed readers; five callerless modules sat
## outside quarantine behind dead preload consts.
## Positive controls paired: a valid save survives
## whole, valid rows inside a tampered save survive.
const Meta := preload("res://game/meta.gd")
const SaveClean := preload(
	"res://addons/save_clean/save_clean.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Control: a valid save round-trips whole.
	var good = Meta.new()
	good.apply_parsed({"farm_wipe_v": 2, "gift_field_v": 3,
		"gold": 123, "crop_stock": {"herb": 4},
		"plot_count": 2,
		"farm_plots": [
			{"state": "full", "seed_kind": "herb",
				"planted_at": 100},
			{"state": "watered", "seed_kind": "swift_mint",
				"watered": true}],
		"mail": [{"sender": "Vex", "kind": "pun", "day": 3,
			"body": "Lettuce be friends.", "read": false}],
		"loadout": ["potion"]}, 777)
	check("control: valid save survives cleaning whole",
		good.gold == 123 and good.farm_herbs == 4 and good.crop_stock.is_empty()
		and str(good.farm_plots[0]["state"]) == "full"
		and str(good.farm_plots[1]["seed_kind"]) == "swift_mint"
		and good.mail.size() == 1 and good.loadout == ["potion"],
		[good.gold, good.crop_stock, good.farm_plots, good.mail])

	# Tampered save: every wrong type at once. Load must
	# complete, valid rows survive, junk drops/clamps.
	var m = Meta.new()
	m.apply_parsed({"farm_wipe_v": 2, "gift_field_v": {"x": 1},
		"kept_relics_by_class": {"shield": {"id": "keen_edge",
			"level": {"deep": true}}},
		"recipe_stock": {"herb_meal": 2, "junk": {"a": 1},
			"neg": -5, "zero": 0},
		"potions": [1, 2], "fish": {"chub": 3},
		"fish_stock": {"chub": 3, "eel": {"a": 1},
			"ghost_fish": 9},
		"farm_storage": {"dagger": 2, "sword": [3]},
		"nightmare_endless_days_total": {"a": 1},
		"farm_timestamp": [99],
		"crop_stock": {"herb": 4, "bad": "lots", "neg": -2},
		"bait_stock": {"worm": 3, "bad": {}},
		"seed_stock": {"herb": 5, "bad": []},
		"seed_affix_tier": {"herb": 2, "bad": {}},
		"berry_picked": {"0": 12345, "1": {"a": 1}},
		"gift_stock": {"gilded_heartseed": 1, "bad": "x"},
		"plot_count": 3,
		"farm_plots": [
			{"state": "full", "seed_kind": "herb",
				"planted_at": {"a": 1}, "nested": {"deep": [1]},
				"pest": {"kind": "aphids", "severity": 2,
					"junk": {"x": 1}}},
			"not a plot",
			{"state": 42, "seed_kind": ["herb"]}],
		"mail": [{"sender": "Vex", "kind": "pun", "day": {"a": 1},
				"body": "hi", "read": "yes"},
			"junk", {"sender": "", "kind": "pun"}],
		"loadout": ["potion", 7, {"a": 1}, "potion", "meal",
			"extra", "fourth"],
		"drafted_relics": ["keen_edge", 7, "keen_edge"],
		"owned_cartridges": ["formation_strike", {"a": 1}],
		"fish_affixes": ["of Ruin", 3],
		"vessel_data": {"name": "Mike", "seed": {"x": 1},
			"body": {"build": {"x": 1}}, "nested": {"x": 1}},
		"season_week": "season_999999",
		"unbanked_shards": 9000000000000,
		"cartridge_scores": {"carts": {"bubble_trappers":
			{"best": {}, "playtime": []}},
			"arcade": {"tables": {"bubble_trappers":
				[{"score": {}}]}}},
		"weekly_friend": {"name": "Vex", "week": "season_1",
			"nested": [1]},
		"season_accum": {"season": 1, "nested": {}},
		"rival_state": {"Iris": {"disposition": "friendly",
			"friendship": {"a": 1}, "grudge": "lots"}}}, 777)
	check("tamper: kept relic level falls back, id survives",
		str(m.kept_relics_by_class["shield"]["id"]) == "keen_edge"
		and int(m.kept_relics_by_class["shield"]["level"]) == 1,
		m.kept_relics_by_class)
	check("tamper: recipe stock keeps only valid counts",
		m.recipe_stock == {"herb_meal": 2}, m.recipe_stock)
	check("tamper: fish and storage keep known valid rows",
		m.fish_stock == {"chub": 3}
		and m.farm_storage == {"dagger": 2},
		[m.fish_stock, m.farm_storage])
	check("tamper: numeric fields fall back, no crash",
		m.nightmare_endless_days_total == 0
		and m.farm_timestamp == 0 and m.potions == 0,
		[m.nightmare_endless_days_total, m.farm_timestamp,
			m.potions])
	check("tamper: stocks clean, valid rows survive",
		m.crop_stock.is_empty() and m.farm_herbs == 4 and m.bait_stock == {"worm": 3}
		and m.seed_stock == {"herb": 5}
		and m.gift_stock == {"heartseed": 1},
		[m.crop_stock, m.bait_stock, m.seed_stock, m.gift_stock])
	check("tamper: int maps keep timestamps and tiers",
		m.seed_affix_tier == {"herb": 2}
		and m.berry_picked == {"0": 12345},
		[m.seed_affix_tier, m.berry_picked])
	check("tamper: plots in place, junk row empty, nested drops",
		m.farm_plots.size() == 3
		and str(m.farm_plots[0]["state"]) == "full"
		and not m.farm_plots[0].has("nested")
		and str(m.farm_plots[0]["pest"]["kind"]) == "aphids"
		and not m.farm_plots[0]["pest"].has("junk")
		and str(m.farm_plots[1]["state"]) == "empty"
		and str(m.farm_plots[2]["state"]) == "empty",
		m.farm_plots)
	check("tamper: mail keeps one clean row",
		m.mail.size() == 1
		and str(m.mail[0]["sender"]) == "Vex"
		and int(m.mail[0]["day"]) == -1
		and bool(m.mail[0]["read"]) == false, m.mail)
	check("tamper: string lists dedupe, cap, drop junk",
		m.loadout == ["potion", "meal"]
		and m.drafted_relics == ["keen_edge"]
		and m.owned_cartridges == ["formation_strike"]
		and m.fish_affixes == ["of Ruin"],
		[m.loadout, m.drafted_relics, m.owned_cartridges])
	check("tamper: vessel normalizes, records drop nested",
		str(m.vessel_data.get("name", "")) == "Mike"
		and typeof(m.vessel_data.get("seed")) == TYPE_INT
		and m.vessel_data.get("body") is Dictionary
		and typeof(m.vessel_data["body"].get("build")) == TYPE_FLOAT
		and not m.vessel_data.has("nested")
		and str(m.weekly_friend.get("name", "")) == "Vex"
		and not m.weekly_friend.has("nested")
		and int(m.season_accum.get("season", -1)) == 1
		and not m.season_accum.has("nested"),
		[m.vessel_data, m.weekly_friend, m.season_accum])
	check("tamper: rival ints fall back, disposition stands",
		str(m.rival_state["Iris"]["disposition"]) == "friendly"
		and typeof(m.rival_state["Iris"]["friendship"]) == TYPE_INT
		and typeof(m.rival_state["Iris"]["grudge"]) == TYPE_INT,
		m.rival_state["Iris"])
	check("tamper: future season week, unbanked migrates capped",
		m.season_week == "" and m.unbanked_shards == 0
		and m.shards == 999999999,
		[m.season_week, m.unbanked_shards, m.shards])
	var legacy = Meta.new()
	legacy.apply_parsed({"farm_wipe_v": 2, "gift_field_v": 3,
		"shards": 10, "unbanked_shards": 25}, 777)
	check("legacy unbanked banks into shards at load",
		legacy.shards == 35 and legacy.unbanked_shards == 0,
		[legacy.shards, legacy.unbanked_shards])
	var board := {}
	for i in 40:
		board["Endless %d Act 1" % (i + 1)] = {
			"rival_damage": 1.0, "rivals": {}}
	for i in 40:
		board["Endless 1 Act 1"]["rivals"]["r%d" % i] = {
			"dealt": 1.0}
	board["Endless 9999 Act 1"] = {"rival_damage": 1.0}
	var cleaned_board: Dictionary = Meta.new().last_scoreboard
	var tamper_board = Meta.new()
	tamper_board.apply_parsed({"farm_wipe_v": 2,
		"gift_field_v": 3, "last_scoreboard": board}, 777)
	cleaned_board = tamper_board.last_scoreboard
	check("tamper: scoreboard rows and rivals capped",
		cleaned_board.size() <= 32
		and not cleaned_board.has("Endless 9999 Act 1")
		and cleaned_board["Endless 1 Act 1"]["rivals"].size() == 16,
		cleaned_board.size())
	var matches_src := FileAccess.get_file_as_string(
		"res://game/matches.gd")
	check("matches shop bundle bypass and ready light",
		matches_src.find("soulshard_purchases_unlocked()") != -1
		and matches_src.find("Color(0.55, 1.0, 0.6)") != -1)
	check("tamper: cartridge scores clean inside cleaner",
		m.cartridge_scores is Dictionary
		and typeof(m.cartridge_scores.get("carts")) == TYPE_DICTIONARY,
		m.cartridge_scores)
	var bomb = Meta.new()
	bomb.apply_parsed({"farm_wipe_v": 2, "gift_field_v": 3,
		"potions": 100000000,
		"recipe_stock": {"herb_meal": 999999}}, 777)
	check("tamper: legacy count expansion capped",
		bomb.potion_items.size() <= 999
		and bomb.recipe_items.size() <= 999
		and bomb.potions <= 999,
		[bomb.potion_items.size(), bomb.recipe_items.size()])
	var pest = Meta.new()
	pest.apply_parsed({"farm_wipe_v": 2, "gift_field_v": 3,
		"plot_count": 1, "farm_plots": [
			{"state": "seeded", "pest": {}}]}, 777)
	check("tamper: empty pest drops, plot stands",
		str(pest.farm_plots[0]["state"]) == "seeded"
		and not pest.farm_plots[0].has("pest"), pest.farm_plots)
	check("control: cleaner unit positives",
		SaveClean.integer(2.9) == 2
		and SaveClean.count_map({"a": 3}) == {"a": 3}
		and SaveClean.string_list(["a", "a"]) == ["a"])

	# Dormant: four dead-preload modules parked, dead
	# preload consts gone from shipped callers.
	# Round179 revived addons/economy/grant.gd with
	# the economy sync and hub adapter caller.
	var registry := FileAccess.get_file_as_string(
		"res://docs/DORMANT_QUARANTINE.md")
	var parked := ["game/pond_hud.gd", "game/hero_level_gates.gd",
		"addons/draft/draft.gd", "addons/ui/item_icon.gd"]
	var all_parked := true
	for path in parked:
		if registry.find("| `" + path + "`") == -1:
			all_parked = false
	check("dormant: four modules registered parked",
		all_parked and registry.count("| `") == 53,
		registry.count("| `"))
	var presets := FileAccess.get_file_as_string(
		"res://export_presets.cfg")
	var excluded := true
	for path in parked:
		if presets.count(path + "*") < 3:
			excluded = false
	check("dormant: four excluded from every preset", excluded)
	var farm_src := FileAccess.get_file_as_string(
		"res://game/farm.gd")
	var main_src := FileAccess.get_file_as_string(
		"res://game/main.gd")
	var hotbar_src := FileAccess.get_file_as_string(
		"res://addons/ui/hotbar.gd")
	check("dormant: dead preload consts removed",
		farm_src.find("pond_hud.gd") == -1
		and main_src.find("addons/draft/draft.gd") == -1
		and main_src.find("hero_level_gates.gd") == -1
		and hotbar_src.find("item_icon.gd") == -1)

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

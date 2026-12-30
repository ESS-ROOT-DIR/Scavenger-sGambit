extends SceneTree
## Round one hundred sixty-six (Micheal 2026-12-29):
## Scavenger alignment slice six. pause_toolkit,
## scoreboard_toolkit, premium_catalog re-sync
## byte-identical from the clean catalog; junk guards
## land, shipped behavior stays by caller adapter:
## pause only Resume/Settings/Main Menu with the
## forced-choice list and the real SettingsUI supplied
## by main, scoreboard numbers/kill credit/rival rows
## exact with the portrait template supplied by main,
## premium prices/bundle/grants/slots byte-exact,
## Gem Store hold and $9.99 bundle hidden/not sold v1,
## mailbox grants untouched.
var PauseTk = load(
	"res://addons/pause_toolkit/pause_toolkit.gd")
var BoardTk = load(
	"res://addons/scoreboard_toolkit/scoreboard_toolkit.gd")
var PremiumTk = load(
	"res://addons/premium_catalog/premium_catalog.gd")

var failures := 0
var passes := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)

## Typed entry points script-error on junk and abort
## the caller, so junk blocks only run once the sync
## lands Variant params; before that the gate check
## itself is the counted red.
func _takes_variant(script: GDScript,
		method: String) -> bool:
	for m in script.get_script_method_list():
		if m["name"] == method:
			for a in m["args"]:
				if int(a["type"]) != TYPE_NIL:
					return false
			return true
	return false

func _arg_count(script: GDScript, method: String) -> int:
	for m in script.get_script_method_list():
		if m["name"] == method:
			return m["args"].size()
	return -1

func _texts(box: Node) -> Array:
	var out: Array = []
	for child in box.find_children("*", "", true, false):
		if child is Label or child is Button:
			out.append(child.text)
	return out

func _init() -> void:
	var forced := ["relic", "relic_affix", "relic_swap",
		"relic_retain", "relic_upgrade", "gambit_relic",
		"gambit_affix", "nemesis_choice",
		"nemesis_premium", "summary", "confirm",
		"prize", "loading"]

	# Pause settled law: entries, origin wrap/clear.
	var tk = PauseTk.new()
	var fired: Array = []
	var actions := {
		"resume": func() -> void: fired.append("resume"),
		"settings": func() -> void: fired.append("settings"),
		"main_menu": func() -> void: fired.append("main_menu")}
	var entries: Array
	if _arg_count(PauseTk, "pause_entries") >= 3:
		entries = tk.pause_entries(actions,
			[{"label": "Settings", "key": "settings"}],
			[{"label": "Main Menu", "key": "main_menu"}])
	else:
		entries = tk.pause_entries(actions)
	var labels: Array = []
	for entry in entries:
		labels.append(entry[0])
	check("pause only resume settings main menu",
		labels == ["Resume", "Settings", "Main Menu"],
		labels)
	entries[1][1].call()
	check("pause settings wraps origin pause",
		fired == ["settings"] and tk.origin == "pause",
		tk.origin)
	check("pause take_origin consumes",
		tk.take_origin() == "pause" and tk.origin == "")
	tk.origin = "pause"
	entries[2][1].call()
	check("pause main menu clears origin",
		fired == ["settings", "main_menu"]
		and tk.origin == "")

	# Forced-choice protection, shipped list exact.
	var forced_ok := true
	if _arg_count(PauseTk, "can_user_replace") >= 4:
		for id in forced:
			forced_ok = forced_ok and PauseTk.is_forced(
				id, forced) and not PauseTk.can_user_replace(
				id, true, "bag", forced)
		forced_ok = forced_ok \
			and PauseTk.can_user_replace(
				"bag", true, "craft", forced) \
			and PauseTk.can_user_replace(
				"relic", false, "bag", forced) \
			and PauseTk.can_user_replace(
				"", false, "pause", forced)
	else:
		for id in forced:
			forced_ok = forced_ok and PauseTk.is_forced(id) \
				and not PauseTk.can_user_replace(
					id, true, "bag")
		forced_ok = forced_ok \
			and PauseTk.can_user_replace(
				"bag", true, "craft") \
			and PauseTk.can_user_replace(
				"relic", false, "bag")
	check("forced panels never user-replaced", forced_ok)
	# Behavior, not source text (string-pin ratchet):
	# main carries the shipped forced list as data.
	var main_consts: Dictionary = load(
		"res://game/main.gd").get_script_constant_map()
	check("main supplies forced list to pause gate",
		main_consts.get("FORCED_PANELS", []) == forced,
		main_consts.get("FORCED_PANELS", []))

	# Pause junk guards (Variant entry points).
	if _takes_variant(PauseTk, "is_forced"):
		check("pause junk forced ids inert",
			not PauseTk.is_forced(null, forced)
			and not PauseTk.is_forced(42, forced)
			and PauseTk.is_forced(" relic ", forced)
			and not PauseTk.can_user_replace(
				"relic", "junk", "bag", forced)
			and PauseTk.freeze(null) == null
			and not PauseTk.any_open([null, 42, "x"]))
		var tk2 = PauseTk.new()
		tk2.open_from(null, 42)
		check("pause junk origin/action inert",
			tk2.origin == "" and not tk2.settings_open())
	else:
		check("pause junk forced ids inert", false,
			"typed entry points")
		check("pause junk origin/action inert", false,
			"typed entry points")

	# Scoreboard settled numbers/kill credit/rival rows.
	var board = BoardTk.new()
	if "icon_path_template" in board:
		board.icon_path_template = \
			"res://assets/icons/portrait_%s.png"
	var fixture := {
		"Act 1": {"rival_damage": 86.0,
			"player_damage": 412.0, "healing": 64.0,
			"rival_kills": 2, "rivals": {
				"climber": {"dealt": 188.0, "taken": 41.0,
					"kills": 1, "archetype": "climber",
					"name": "Vex", "title": "Zephyr"},
				"phantom": {"dealt": 0.0, "taken": 0.0,
					"kills": 0, "archetype": "phantom",
					"name": "Nyx", "title": "Lilith"}}},
		"Act 2": {"rival_damage": 0.0, "player_damage": 0.0,
			"healing": 0.0, "rival_kills": 0, "rivals": {}},
		"Act 3": {"rival_damage": 154.0,
			"player_damage": 621.0, "healing": 128.0,
			"rival_kills": 2, "rivals": {
				"monk": {"dealt": 244.0, "taken": 57.0,
					"kills": 1, "archetype": "monk",
					"name": "Jin", "title": "Wukong"}}}}
	var totals: Dictionary = board.totals(fixture)
	check("scoreboard totals exact",
		totals == {"rival_damage": 240.0,
			"player_damage": 1033.0, "healing": 192.0,
			"rival_kills": 4}, totals)
	var box := VBoxContainer.new()
	root.add_child(box)
	var tapped: Array = []
	board.build(box, fixture, "Atlas",
		func(arch: String) -> void: tapped.append(arch),
		func(arch: String) -> Dictionary:
			return {"name": "?", "title": "?"})
	var texts := _texts(box)
	check("scoreboard render rows exact",
		"SCOREBOARD · You, Atlas" in texts
		and "Act 1" in texts and "Act 3" in texts
		and "Act 2" not in texts
		and "    Vex  ›" in texts
		and "    Jin  ›" in texts
		and "    Nyx  ›" not in texts
		and "TOTAL" in texts and "240" in texts
		and "1033" in texts and "192" in texts,
		texts)
	var icon_rect: TextureRect = board.icon("Atlas")
	check("scoreboard portrait icon loads",
		icon_rect.texture != null)
	# Main scene behavior: real SettingsUI hosted by
	# the pause kit, pause rows exact, board template.
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var settings_ui = main._pause_toolkit.settings_ui
	check("main supplies real SettingsUI to pause kit",
		settings_ui != null
		and settings_ui.find_children(
			"*", "HSlider", true, false).size() >= 2)
	main._show_pause_panel()
	var pause_labels: Array = []
	for child in main._panel_box.get_children():
		if child is Button:
			pause_labels.append(child.text)
	check("main pause entries adapter exact rows",
		pause_labels == ["Resume", "Settings",
			"Main Menu"], pause_labels)
	check("main supplies portrait template to board",
		str(main._scoreboard_toolkit.icon_path_template) \
			== "res://assets/icons/portrait_%s.png"
		and main._scoreboard_toolkit.icon(
			"Atlas").texture != null)
	main.queue_free()
	paused = false

	# Scoreboard junk guards.
	if _takes_variant(BoardTk, "build"):
		var junk: Dictionary = board.clean({
			"Act 1": {"rival_damage": NAN,
				"player_damage": INF, "healing": -5.0,
				"rival_kills": "3", "rivals": {
					"climber": {"dealt": "12.5",
						"taken": true, "kills": NAN,
						"name": "Vex", "title": "Zephyr"}}},
			"Act 9": {"rival_damage": 10.0},
			"junk": 42})
		var row: Dictionary = junk.get("Act 1", {})
		check("scoreboard junk cleans safe",
			junk.size() == 1
			and float(row.get("rival_damage", -1.0)) == 0.0
			and float(row.get("player_damage", -1.0)) == 0.0
			and float(row.get("healing", -1.0)) == 0.0
			and int(row.get("rival_kills", -1)) == 3
			and board.clean(null).is_empty()
			and board.clean(42).is_empty(), junk)
		var junk_box := VBoxContainer.new()
		root.add_child(junk_box)
		board.build(junk_box, null, null, 42, "x")
		check("scoreboard junk build header only",
			_texts(junk_box).size() == 7,
			_texts(junk_box))
	else:
		check("scoreboard junk cleans safe", false,
			"typed entry points")
		check("scoreboard junk build header only", false,
			"typed entry points")

	# Premium settled prices/slots/placements exact.
	var premium = PremiumTk.new()
	var rows: Array = premium.decoration_rows([], 1000)
	var prices: Array = []
	var titles: Array = []
	for r in rows:
		prices.append(int(r["price"]))
		titles.append(str(r["title"]))
	check("premium decoration prices exact",
		prices == [50, 90, 140, 200, 275, 350]
		and titles == ["Stone Lantern", "Flower Arch",
			"Koi Statue", "Crystal Garden",
			"Golden Scarecrow", "Vine Gem Gate"],
		[prices, titles])
	var bought: Dictionary = premium.buy_decoration(
		"stone_lantern", [], 100)
	check("premium buy decoration exact",
		bool(bought["ok"]) and int(bought["price"]) == 50
		and int(bought["gems_after"]) == 50
		and bought["owned"] == ["stone_lantern"], bought)
	var refused: Dictionary = premium.buy_decoration(
		"vine_gem_gate", [], 100)
	check("premium buy refused keeps gems",
		not bool(refused["ok"])
		and str(refused["reason"]) == "needs_premium"
		and int(refused["gems_after"]) == 100, refused)
	check("premium slot prices exact",
		premium.profile_slot_price(0) == 150
		and premium.profile_slot_price(1) == 250
		and premium.profile_slot_price(2) == 400
		and premium.profile_slot_price(3) == -1
		and premium.profile_capacity(3) == 4
		and premium.profile_path(0) == "user://meta.json"
		and premium.profile_path(2) \
			== "user://meta_profile2.json")
	var slot: Dictionary = premium.buy_profile_slot(
		{"extra_slots": 0, "active": 0}, 800)
	check("premium buy slot exact",
		bool(slot["ok"]) and int(slot["price"]) == 150
		and int(slot["gems_after"]) == 650
		and int(slot["registry"]["extra_slots"]) == 1,
		slot)
	var place: Dictionary = premium.placement_for(
		"koi_statue", {})
	check("premium placement default exact",
		place == {"x": -18.0, "z": -4.0, "yaw": 0.6},
		place)
	var reg_path := "user://round166_registry.json"
	check("premium registry roundtrip exact",
		premium.save_registry(
			{"extra_slots": 2, "active": 1}, reg_path)
		and premium.load_registry(reg_path) \
			== {"extra_slots": 2, "active": 1})

	# Premium junk guards: never a freebie.
	if _takes_variant(PremiumTk, "buy_decoration"):
		var junk_buy: Dictionary = premium.buy_decoration(
			"stone_lantern", [], NAN)
		var bool_buy: Dictionary = premium.buy_decoration(
			"stone_lantern", [], true)
		check("premium junk gems never buy",
			not bool(junk_buy["ok"])
			and not bool(bool_buy["ok"])
			and premium.profile_slot_price(NAN) == -1
			and premium.clean_registry(
				{"extra_slots": NAN, "active": INF}) \
				== {"extra_slots": 0, "active": 0}
			and premium.clean_decorations(
				["junk", 42, null]).is_empty(),
			[junk_buy, bool_buy])
	else:
		check("premium junk gems never buy", false,
			"typed entry points")

	# Bundle/gem store hold: placeholder grants nothing,
	# $9.99 label exact, cash hidden in release gate.
	var meta = load("res://game/meta.gd").new()
	var gems_before: int = meta.gems
	var placeholder: Dictionary = \
		meta.purchase_placeholder("bundle")
	check("bundle placeholder grants nothing",
		not bool(placeholder["ok"])
		and meta.gems == gems_before
		and not meta.bundle_owned)
	check("bundle label 9.99 exact",
		"$9.99" in meta.bundle_label()
		and "+2000 shards" in meta.bundle_label()
		and "+500" in meta.bundle_label(),
		meta.bundle_label())
	var gate = load(
		"res://addons/release_gate/release_gate.gd")
	check("gem store cash behind release gate",
		not gate.cash_store_visible(true)
		and gate.cash_store_visible(false))
	var grants_consts: Dictionary = load(
		"res://game/mailbox_grants.gd") \
		.get_script_constant_map()
	check("mailbox grants surface present unchanged",
		int(grants_consts.get(
			"CURRENCY_CAPS", {}).get("gems", 0)) == 1000,
		grants_consts.get("CURRENCY_CAPS", {}))

	# Plugin shells adopted with the sync.
	for addon in ["pause_toolkit", "scoreboard_toolkit",
			"premium_catalog"]:
		check("plugin shell " + addon,
			FileAccess.file_exists(
				"res://addons/%s/plugin.cfg" % addon)
			and FileAccess.file_exists(
				"res://addons/%s/plugin.gd" % addon))

	print("passes: ", passes, " failures: ", failures)
	quit(1 if failures > 0 else 0)

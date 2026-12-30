extends SceneTree
## Round one hundred sixty-seven (Micheal 2026-12-29):
## Scavenger alignment slice seven. farm_paths,
## nemesis_toolkit, hud_toolkit re-sync byte-identical
## from the clean catalog; junk guards land, shipped
## behavior stays by caller adapter: farm shop/field
## dirt routes and stone bed ride the game adapter,
## nemesis terrain table and ally/reward resolvers
## ride NemesisAct5, HUD wallet/shield geometry exact
## with the full-height hard-blue overlay restored
## by main after every catalog update.
var FarmTk = load(
	"res://addons/farm_paths/farm_paths.gd")
var NemTk = load(
	"res://addons/nemesis_toolkit/nemesis_toolkit.gd")
var HudTk = load(
	"res://addons/hud_toolkit/hud_toolkit.gd")
var Adapter = load(
	"res://game/farm_path_routes.gd")
var Act5 = load("res://game/nemesis_act5.gd")
var Layout = load("res://game/farm_layout.gd")
var Stations = load(
	"res://addons/cooking_stations/cooking_stations.gd")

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

func _arg_count(script: Variant,
		method: String) -> int:
	if script == null:
		return -1
	for m in script.get_script_method_list():
		if m["name"] == method:
			return m["args"].size()
	return -1

func _takes_variant(script: Variant,
		method: String) -> bool:
	if script == null:
		return false
	for m in script.get_script_method_list():
		if m["name"] == method:
			for a in m["args"]:
				if int(a["type"]) != TYPE_NIL:
					return false
			return true
	return false

func _anchors(shop_on: bool,
		gift_on: bool) -> Dictionary:
	var yard: Vector2 = Layout.tiki_at()
	var tiki: Vector2 = Stations.positions(yard,
		(Layout.SPAWN_AT - yard).normalized())["cauldron"]
	var layout: Dictionary = Layout.build(4242, 8)
	var gate_z: float = Layout.FIELD_AT.y \
		+ float(layout["field_half"]) + 0.9
	return {"hut": Layout.hut_at(),
		"forge": Layout.forge_at(),
		"mailbox": Layout.MAILBOX_AT,
		"spawn": Layout.SPAWN_AT, "tiki": tiki,
		"dock": layout["pier"]["landing"],
		"shop_path": shop_on,
		"gift_field_path": gift_on,
		"field_gates": [
			Vector2(Layout.FIELD_AT.x, gate_z),
			Vector2(Layout.FIELD2_AT.x, gate_z)]}

func _near(pts: Array, at: Vector2,
		tol: float) -> bool:
	for p in pts:
		if Vector2(p).distance_to(at) < tol:
			return true
	return false

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	# --- farm adapter settled routes ---
	var routes: Dictionary = {}
	if Adapter != null:
		routes = Adapter.routes(_anchors(true, true))
	var stone: Array = routes.get("stone", {}) \
		.get("points", [])
	var drive: Array = routes.get("driveway", {}) \
		.get("points", [])
	check("farm adapter six routes kinds widths",
		routes.size() == 6
		and str(routes.get("road", {}).get("kind", "")) \
			== "paved"
		and str(routes.get("shop", {}).get("kind", "")) \
			== "dirt"
		and str(routes.get("fields", {}).get("kind", "")) \
			== "dirt"
		and absf(float(routes.get("road", {}) \
			.get("width", 0.0)) - 4.2) < 0.001
		and absf(float(routes.get("stone", {}) \
			.get("width", 0.0)) - 2.7) < 0.001,
		routes.keys())
	check("farm junction stone line exact shipped",
		stone.size() > 15 and drive.size() > 2
		and absf(stone[0].y
			- (Layout.SPAWN_AT.y + 5.5)) < 0.01
		and drive[drive.size() - 1] \
			.distance_to(stone[0]) < 0.6
		and absf(stone[0].x - stone[stone.size() - 1].x) \
			< 0.01,
		[stone[0] if stone.size() > 0 else "none",
			drive[drive.size() - 1] \
				if drive.size() > 0 else "none"])
	var gates: Array = _anchors(true, true)["field_gates"]
	var fpts: Array = routes.get("fields", {}) \
		.get("points", [])
	var shop_pts: Array = routes.get("shop", {}) \
		.get("points", [])
	check("farm shop door and field gates exact",
		shop_pts.size() > 4
		and absf(shop_pts[0].x) < 0.01
		and shop_pts[shop_pts.size() - 1] \
			.distance_to(Layout.forge_at()) > 3.0
		and shop_pts[shop_pts.size() - 1] \
			.distance_to(Layout.forge_at()) < 6.5
		and _near(fpts, gates[0], 0.6)
		and _near(fpts, gates[1], 0.6),
		[shop_pts.size(), fpts.size()])
	var off: Dictionary = {}
	if Adapter != null:
		off = Adapter.routes(_anchors(false, false))
	check("farm toggles off routes absent",
		off.size() == 4 and not off.has("shop")
		and not off.has("fields"), off.keys())
	check("farm clearance road shop grass",
		Adapter != null
		and not Adapter.clear_of_paths(
			routes["road"]["points"][10], routes)
		and not Adapter.clear_of_paths(
			shop_pts[shop_pts.size() / 2], routes)
		and Adapter.clear_of_paths(
			Vector2(-30, 16), routes))
	# Catalog junk guards: Variant entry points.
	var ftk = FarmTk.new()
	var junk_routes: Dictionary = {}
	if _takes_variant(FarmTk, "routes"):
		junk_routes = ftk.routes({"house": "junk"})
		ftk.road_width = "wide"
		var good: Dictionary = ftk.routes({
			"house": Vector2(-15, 12),
			"workshop": Vector2(15, 12),
			"mailbox": Vector2(2.3, 12),
			"spawn": Vector2(0, 8),
			"yard": Vector2(0, -16),
			"dock": Vector2(-20, -10)})
		check("farm junk anchors refused width defaults",
			junk_routes.is_empty()
			and absf(float(good.get("road", {}) \
				.get("width", 0.0)) - 4.2) < 0.001,
			[junk_routes.keys(), good.keys()])
	else:
		check("farm junk anchors refused width defaults",
			false, "typed routes")
	check("farm junk clear margin inert",
		_takes_variant(FarmTk, "clear_of_paths")
		and ftk.clear_of_paths(Vector2(-30, 16),
			routes, "junk")
		and not ftk.clear_of_paths("junk", routes, 0.4))
	# Built visuals through the adapter.
	var host := Node3D.new()
	root.add_child(host)
	var proot: Node = null
	var stone_count := 0
	var bodies := 0
	if Adapter != null:
		var refs: Dictionary = Adapter.build(host,
			_anchors(true, true),
			func(_p: Vector2) -> float: return 0.0)
		proot = refs.get("root")
		if proot != null:
			for child in proot.get_children():
				if str(child.name).begins_with("Stone") \
						and not "Dirt" in str(child.name):
					stone_count += 1
				if child is StaticBody3D:
					bodies += 1
	check("farm build bed shop field dock names",
		proot != null
		and proot.has_node("PavedRoad")
		and proot.has_node("StonePathDirt")
		and proot.has_node("StonePathDirtCore")
		and proot.has_node("ShopPath")
		and proot.has_node("FieldPath")
		and proot.has_node("DirtDockPath")
		and stone_count == stone.size() * 2
		and bodies == 0,
		[stone_count, bodies])
	# Cached map clearance: same map, same answer,
	# map untouched after repeated scatter asks.
	var clear_ok := true
	for i in 200:
		clear_ok = clear_ok and Adapter != null \
			and Adapter.clear_of_paths(
				Vector2(-30, 16), routes) \
			and not Adapter.clear_of_paths(
				routes["road"]["points"][10], routes)
	check("farm cached routes clearance deterministic",
		clear_ok and routes.size() == 6)
	# --- nemesis settled law ---
	var profile: Array = []
	if Act5 != null and _arg_count(Act5,
			"terrain_profile") >= 1:
		profile = Act5.terrain_profile(4)
	check("nemesis terrain table five rows clamp",
		profile == [3.8, 24.0, 0.55, 0.65, 8.0, 1.45]
		and Act5.terrain_profile(99) == profile
		and Act5.terrain_profile(0) \
			== [4.3, 34.0, 0.45, 0.35, 7.0, 1.35],
		profile)
	var state := {
		"Iris": {"disposition": "friendly",
			"friendship": 800},
		"Mara": {"disposition": "nemesis",
			"friendship": 0},
		"Vex": {"disposition": "enemy",
			"friendship": 0}}
	check("nemesis identity by disposition not slot",
		NemTk.disposition_name(state, "nemesis") == "Mara"
		and NemTk.body_index(
			["Iris", "Mara", "Vex"], "Mara") == 1
		and NemTk.body_index([], "Mara") == -1)
	var ally_fn := func(rival_state: Dictionary) \
			-> Dictionary:
		return Act5.ally_for({"rivals": rival_state})
	var tk = NemTk.new()
	var plan: Dictionary = {}
	if _arg_count(NemTk, "begin_arena") >= 3:
		plan = tk.begin_arena(
			["Iris", "Mara", "Vex"], state, ally_fn)
	check("nemesis plan ally friendship gate joins",
		bool(plan.get("ok", false))
		and str(plan.get("nemesis_name", "")) == "Mara"
		and int(plan.get("nemesis_index", -1)) == 1
		and str(plan.get("ally_name", "")) == "Iris"
		and int(plan.get("ally_index", -1)) == 0
		and str(plan.get("ally_mode", "")) == "ally",
		plan)
	var low_state := state.duplicate(true)
	low_state["Iris"]["friendship"] = 400
	var tk_low = NemTk.new()
	var low_plan: Dictionary = {}
	if _arg_count(NemTk, "begin_arena") >= 3:
		low_plan = tk_low.begin_arena(
			["Iris", "Mara", "Vex"], low_state, ally_fn)
	check("nemesis ally under friendship solo",
		int(low_plan.get("ally_index", -2)) == -1
		and str(low_plan.get("ally_mode", "")) == "solo",
		low_plan)
	var again: Dictionary = {}
	if _arg_count(NemTk, "begin_arena") >= 3:
		again = tk.begin_arena(
			["Iris", "Mara", "Vex"], state, ally_fn)
	check("nemesis arena opens exactly once",
		not bool(again.get("ok", true))
		and str(again.get("reason", "")) \
			== "arena_already_open", again)
	var reward_fn := func(week: String,
			rewarded: String) -> Dictionary:
		return Act5.resolve_kill({
			"season_week": week,
			"nemesis_reward_week": rewarded})
	var reward: Dictionary = {}
	if _arg_count(NemTk, "begin_reward") >= 3:
		reward = tk.begin_reward(
			"2026-W52", "2026-W51", reward_fn)
	check("nemesis reward first choices exact",
		bool(reward.get("ok", false))
		and bool(reward.get("first", false))
		and reward.get("reward_choices", []) \
			== ["kept_relic_upgrade",
				"main_ability_upgrade",
				"epic_cartridge"]
		and str(reward.get("reward_week", "")) \
			== "2026-W52", reward)
	check("nemesis claim once offered only",
		not bool(tk.claim_premium("junk") \
			.get("ok", true))
		and bool(tk.claim_premium(
			"main_ability_upgrade").get("ok", false))
		and not bool(tk.claim_premium(
			"epic_cartridge").get("ok", true))
		and not tk.premium_pending())
	var tk_repeat = NemTk.new()
	var repeat: Dictionary = {}
	if _arg_count(NemTk, "begin_reward") >= 3:
		repeat = tk_repeat.begin_reward(
			"2026-W52", "2026-W52", reward_fn)
	var resolved_again: Dictionary = {}
	if _arg_count(NemTk, "begin_reward") >= 3:
		resolved_again = tk_repeat.begin_reward(
			"2026-W53", "2026-W52", reward_fn)
	check("nemesis repeat reward resolves once",
		bool(repeat.get("ok", false))
		and not bool(repeat.get("first", true))
		and int(repeat.get("repeat_reward", {}) \
			.get("shards", 0)) == 25
		and int(repeat.get("repeat_reward", {}) \
			.get("gems", 0)) == 1
		and not bool(resolved_again.get("ok", true)),
		[repeat, resolved_again])
	check("nemesis junk state inert variant",
		_takes_variant(NemTk, "plan_arena")
		and NemTk.new().plan_arena(
			"junk", 42).get("ok", true) == false)
	var bonus: Dictionary = Act5.arena_bonus(
		{"difficulty": 3})
	check("nemesis bonus nightmare hp15 dmg10 exact",
		absf(float(bonus.get("hp_mult", 0.0)) - 1.5) \
			< 0.0001
		and absf(float(bonus.get("damage_mult", 0.0)) \
			- 1.0) < 0.0001, bonus)
	var Meta = load("res://game/meta.gd")
	var meta = Meta.new()
	meta.record_nemesis_kill(2)
	var hell_wins: int = meta.nightmare_nemesis_wins
	meta.record_nemesis_kill(3)
	check("prestige nightmare nemesis win only",
		hell_wins == 0
		and meta.nightmare_nemesis_wins == 1)
	var MainScript = load("res://game/main.gd")
	check("secret grading endless approved untouched",
		MainScript.new().has_method(
			"_roll_endless_nemesis")
		and MainScript.nemesis_relic_target(0, false) == 1
		and MainScript.nemesis_relic_target(3, false) == 4
		and MainScript.nemesis_relic_target(0, true) == 5)
	# --- hud settled geometry through main adapter ---
	var hud = HudTk.new() if _arg_count(HudTk,
		"build") >= 3 else null
	check("hud instance kit variant entry points",
		hud != null
		and _takes_variant(HudTk, "build")
		and _takes_variant(HudTk, "update")
		and _takes_variant(HudTk, "set_live"))
	var nodes: Dictionary = {}
	if hud != null and _takes_variant(HudTk, "build"):
		hud.portrait_path_template = \
			"res://assets/icons/portrait_%s.png"
		hud.default_title = "Atlas"
		hud.shield_color = Color(0.08, 0.66, 1.0, 0.84)
		var layer := CanvasLayer.new()
		root.add_child(layer)
		nodes = hud.build(layer, Control.new(),
			Control.new(), Control.new())
	var wallet: Control = nodes.get("wallet_box")
	var unit_root: Control = nodes.get("unit_root")
	check("hud wallet unit geometry pinned",
		wallet != null and unit_root != null
		and wallet.offset_left == -430
		and wallet.offset_right == -178
		and wallet.offset_top == 14
		and wallet.offset_bottom == 64
		and unit_root.scale == Vector2(0.7, 0.7)
		and unit_root.pivot_offset == Vector2(8, 38),
		[wallet.offset_left if wallet else "none",
			unit_root.scale if unit_root else "none"])
	var applied := ""
	if hud != null and not nodes.is_empty():
		applied = hud.update(nodes, {
			"health": 90.0, "max_health": 100.0,
			"bubble": 20.0, "started": true,
			"revealed": true, "run_over": false,
			"hub_mode": false, "level": 7, "xp": 10,
			"xp_per_level": 65, "class_id": "shield",
			"class_title": "Atlas",
			"portrait_class": "",
			"currency_a": 63, "currency_b": 284,
			"buffs": ["Meal"], "hud_text": "Act 1"})
	var cur_a: Label = nodes.get("currency_a_hud")
	var cur_b: Label = nodes.get("currency_b_hud")
	var hp_label: Label = nodes.get("hp_label")
	check("hud update currency label portrait",
		applied == "shield"
		and cur_a != null and cur_a.text == "63"
		and cur_b != null and cur_b.text == "284"
		and hp_label != null
		and hp_label.text == "90 / 100  +20",
		[applied,
			cur_a.text if cur_a else "none",
			cur_b.text if cur_b else "none",
			hp_label.text if hp_label else "none"])
	check("hud junk state inert",
		hud != null and not nodes.is_empty()
		and hud.update(nodes, "junk") == ""
		and hud.update("junk", {}) == "")
	if hud != null and not nodes.is_empty():
		hud.set_live(nodes, null, null, null, null,
			false, true, false, false, false)
	check("hud live gate hub mode hud only",
		hud != null and not nodes.is_empty()
		and nodes["hud"].visible
		and not nodes["hp_bar"].visible)
	# Live main: overlay full height hard blue, numbers
	# on top, wallet alias keys stand.
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 0
	main._start_run("shield")
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	main._started = true
	main._revealed = true
	main._run_over = false
	if main._panel:
		main._panel.visible = false
	main._level = 7
	main._recompute_stats(true)
	var hp: Node = main._player_health
	hp.health = main._max_health
	main._health = hp.health
	hp.reset_bubbles_act_clean()
	main.set_meta("sprite_next", 0.0)
	main._tick_sprite_mend("sprite")
	main.set_meta("sprite_next", 0.0)
	main._tick_sprite_mend("sprite")
	main._update_phase(true, 0.0)
	var overlay: Panel = main.get_meta(
		"shield_overlay", null)
	var gloss: ColorRect = main.get_meta(
		"shield_overlay_gloss", null)
	var label: Label = main.get_meta("hp_label", null)
	var style := overlay.get_theme_stylebox("panel") \
		as StyleBoxFlat if overlay else null
	check("hud live shield full height hard blue",
		overlay != null and overlay.visible
		and absf(overlay.position.y - 66.0) < 0.01
		and absf(overlay.size.y - 32.0) < 0.01
		and absf(overlay.position.x
			+ overlay.size.x - 462.0) < 0.01
		and style != null
		and absf(style.bg_color.a - 0.84) < 0.01
		and style.border_color.a >= 0.98
		and gloss != null
		and absf(gloss.size.y - 7.0) < 0.01
		and label.get_index() > overlay.get_index(),
		[overlay.position if overlay else "none",
			overlay.size if overlay else "none",
			style.bg_color if style else "none"])
	check("hud live wallet aliases gem shard",
		main._hud_nodes.get("gem_box") != null
		and main._hud_nodes.get("gem_hud") != null
		and main._hud_nodes.get("shard_hud") != null
		and main._gem_box \
			== main._hud_nodes.get("gem_box"))
	# Plugin shells and manifest truth.
	var shells := true
	for addon in ["farm_paths", "nemesis_toolkit",
			"hud_toolkit"]:
		shells = shells and FileAccess.file_exists(
			"res://addons/%s/plugin.cfg" % addon) \
			and FileAccess.file_exists(
			"res://addons/%s/plugin.gd" % addon)
	check("plugin shells all three", shells)
	var manifest: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(
			"res://docs/COMPLIANCE_MANIFEST.json"))
	var rows: Dictionary = manifest.get("addons", {})
	var identical := true
	for addon in ["farm_paths", "nemesis_toolkit",
			"hud_toolkit"]:
		identical = identical and str(rows.get(addon, {}) \
			.get("status", "")) == "identical"
	check("manifest three identical round167",
		identical)
	print("passes: ", passes, " failures: ", failures)
	quit(1 if failures > 0 else 0)

extends SceneTree
## Overnight round seventeen (2026-12-19): clocks and
## promises. Gambit per-act caps/decay never reset (only
## dormant push did), elixir/recipe bonuses outlived
## their clocks inside an act, end-run sell dropped
## gold ore/reagents/crafted, pest clock rewound crop
## progress retroactively, farm ready-light lit two
## rows of twenty, ad outcomes were erased next frame,
## MAIL showed the jump icon, weapon cycling lied
## (crit row read a weapon not held), duplicate
## difficulty selector broke the slider label law.
## Positive controls paired throughout.
var Gambit = load("res://game/gambit.gd")
var RunEconomy = load("res://game/run_economy.gd")
var PlotVisuals = load(
	"res://game/plot_stage_visuals.gd")
const Pad := preload("res://game/gamepad_layout.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func has_static(script: Script, method: String) -> bool:
	for m in script.get_script_method_list():
		if str(m.get("name", "")) == method:
			return true
	return false

func _init() -> void:
	# --- Gambit caps are per act, not per run.
	var st: Dictionary = Gambit.new_state()
	check("control node cap pays forty then stops",
		Gambit.earn(st, 40, "node", 0) == 40
		and Gambit.earn(st, 1, "node", 0) == 0)
	check("control rival decay five two one zero",
		Gambit.earn_rival_kill(st, "iris", 0) == 5
		and Gambit.earn_rival_kill(st, "iris", 0) == 2
		and Gambit.earn_rival_kill(st, "iris", 0) == 1
		and Gambit.earn_rival_kill(st, "iris", 0) == 0)
	var reset_ok := false
	if has_static(Gambit, "new_act"):
		Gambit.call("new_act", st)
		reset_ok = Gambit.earn(st, 1, "node", 0) == 1 \
			and Gambit.earn_rival_kill(st, "iris", 0) == 5
	check("new act resets caps and rival decay", reset_ok)
	# Rival kills fold the same bonus multipliers as
	# every other source (featured/prestige/loop).
	var mult_ok := false
	for m in Gambit.get_script_method_list():
		if str(m.get("name", "")) == "earn_rival_kill" \
				and (m.get("args", []) as Array).size() >= 4:
			var st2: Dictionary = Gambit.new_state()
			mult_ok = int(Gambit.call(
				"earn_rival_kill", st2, "vex", 0, 2.0)) == 10
	check("rival kill folds bonus multiplier", mult_ok)

	# --- Sell tiers single-sourced: end-run pays what
	# act-win pays, gold ore and seasonal included.
	var tiers_ok := false
	if has_static(RunEconomy, "material_tiers"):
		var tiers: Dictionary = RunEconomy.call("material_tiers")
		tiers_ok = int(tiers.get("gold_ore", 0)) == 5 \
			and int(tiers.get("wood", 0)) == 1 \
			and int(tiers.get("cooked_meat", 0)) == 3 \
			and tiers.size() >= 20
	check("material tiers cover gold ore seasonal",
		tiers_ok)
	check("control convert home pays tier gold",
		RunEconomy.convert_home(
			[{"tier": 5, "count": 2}], true) == 100)

	# --- Pest clock: progress never rewinds. Banked
	# segments: full speed to landing, slowed while
	# pested, full speed after tend clears.
	var span: int = PlotVisuals.get("HALF_GROW_SECONDS")
	var t0 := 1000000
	var clean := {"state": "half", "half_at": t0}
	check("control pest free exactly twenty four hours",
		absf(PlotVisuals.clock_progress(
			clean, t0 + span) - 1.0) < 0.001
		and absf(PlotVisuals.clock_progress(
			clean, t0 + span / 2) - 0.5) < 0.001)
	var sprinkler := {"state": "half", "half_at": t0,
		"sprinkler_clock": true}
	check("control sprinkler exactly twelve hours",
		absf(PlotVisuals.clock_progress(
			sprinkler, t0 + span / 2) - 1.0) < 0.001)
	var plot := {"state": "half", "half_at": t0}
	var land := t0 + 20 * 3600
	var before: float = PlotVisuals.clock_progress(plot, land)
	var pest_ok := false
	if has_static(PlotVisuals, "bank_growth"):
		PlotVisuals.call("bank_growth", plot, land)
		plot["pest"] = {"kind": "blight", "severity": 3,
			"growth_mult": 0.4}
		var during: float = PlotVisuals.clock_progress(
			plot, land + 2 * 3600)
		PlotVisuals.call("bank_growth", plot, land + 2 * 3600)
		plot.erase("pest")
		var after: float = PlotVisuals.clock_progress(
			plot, land + 3 * 3600)
		pest_ok = before > 0.83 and during > before \
			and during < before + 0.05 and after > during \
			and after < before + 0.09
	check("pest slows forward never rewinds", pest_ok,
		before)

	# --- Weapon cycling gone: always-best is the law,
	# no binding promises a swap that never happens.
	check("no hotbar cycle bindings anywhere",
		not Pad.DEFAULT_BINDINGS.has("hotbar_prev")
		and not Pad.DEFAULT_BINDINGS.has("hotbar_next")
		and not Pad.KEYBOARD.has("hotbar_cycle")
		and "hotbar_prev" not in Pad.ACTIONS)
	var main_text := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("main has no cycle weapon or difficulty list",
		main_text.find("_cycle_weapon") < 0
		and main_text.find("Difficulty: %s%s") < 0)
	check("node toast states paid shards",
		main_text.find("+1 shard") < 0)

	# --- MAIL action wears read art, not jump art.
	var touch = load("res://game/touch_controls.gd").new()
	var icons: Dictionary = touch._action_icons
	check("mail icon is read art not jump",
		icons.has("MAIL")
		and icons["MAIL"] != icons.get("JUMP"))
	touch.free()

	# --- Buff expiry tick: elixir and recipe bonuses
	# die with their clocks inside an act.
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var now := int(Time.get_unix_time_from_system())
	main._meta.active_elixir_until = now - 10
	main._meta.active_recipe = "herb_meal"
	main._meta.active_recipe_until = now - 10
	main._elixir_damage_bonus = 0.15
	main._recipe_damage_bonus = 0.10
	var expiry_ok := false
	if main.has_method("_tick_buff_expiry"):
		main._tick_buff_expiry()
		expiry_ok = main._elixir_damage_bonus == 0.0 \
			and main._recipe_damage_bonus == 0.0
	check("elixir recipe bonuses expire mid act",
		expiry_ok,
		[main._elixir_damage_bonus,
			main._recipe_damage_bonus])
	# Control: a live elixir keeps its bonus.
	main._meta.active_elixir_until = now + 3600
	main._apply_elixir_buff()
	if main.has_method("_tick_buff_expiry"):
		main._tick_buff_expiry()
	check("control live elixir bonus stands",
		main._elixir_damage_bonus > 0.0,
		main._elixir_damage_bonus)
	main.queue_free()
	await process_frame

	# --- Farm ready-light: lit exactly when buyable,
	# ad outcome survives the frame.
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	farm.meta.gold = 60
	farm.meta.plot_count = 7 # next plot 190 gold
	farm.meta.embers = 0
	farm.meta.best_act = 4
	farm._show_bag("shop", true)
	await process_frame
	var seed_b: Button = farm.find_child(
		"SeedBuyButton_herb", true, false)
	var plot_b: Button = farm.find_child(
		"PlotBuyButton", true, false)
	var fert_b: Button = farm.find_child(
		"FertilizerButton", true, false)
	check("seed row lit plot fert dark at sixty gold",
		seed_b != null
		and seed_b.modulate == Color(0.55, 1.0, 0.6)
		and plot_b != null
		and plot_b.modulate == Color.WHITE
		and fert_b != null
		and fert_b.modulate == Color.WHITE,
		[seed_b, plot_b, fert_b])
	farm.meta.gold = 100000
	farm.meta.embers = 100
	farm._show_bag("shop", true)
	await process_frame
	plot_b = farm.find_child("PlotBuyButton", true, false)
	fert_b = farm.find_child("FertilizerButton", true, false)
	check("control rich plot fert rows lit",
		plot_b != null
		and plot_b.modulate == Color(0.55, 1.0, 0.6)
		and fert_b != null
		and fert_b.modulate == Color(0.55, 1.0, 0.6))
	farm.meta.remove_ads = false
	farm._on_ad_hook("gold")
	await process_frame
	await process_frame
	check("ad outcome survives frame refresh",
		farm._last_say.find("not wired") >= 0,
		farm._last_say)
	farm.queue_free()
	await process_frame

	print("overnight round17: %s" % (
		"all pass" if failures == 0 else "FAILURES"))
	quit(1 if failures > 0 else 0)

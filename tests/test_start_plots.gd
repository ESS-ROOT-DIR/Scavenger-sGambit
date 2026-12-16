extends SceneTree
## Regression: start is exactly 9 plots (Micheal). Fresh meta,
## wipe/new game, and save migration all pinned.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	if ok:
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)
func _init() -> void:
	var Meta = load("res://game/meta.gd")
	var m = Meta.new()
	check("fresh start exactly 9 plots", m.plot_count == 9, m.plot_count)
	# Expanded save, then wipe: back to exactly 9.
	m.plot_count = 48
	m.farm_plots.resize(48)
	m.wipe(0, false)
	check("wipe resets to 9 plots", m.plot_count == 9, m.plot_count)
	check("wipe clears plot states", m.farm_plots.is_empty())
	# Migration: missing plot_count defaults 9, bought plots kept,
	# absurd values capped, plot states trimmed to count.
	var m2 = Meta.new()
	m2.apply_parsed({})
	check("missing plot_count defaults 9", m2.plot_count == 9, m2.plot_count)
	var m3 = Meta.new()
	m3.apply_parsed({"farm_wipe_v": 2, "plot_count": 16, "farm_plots": []})
	check("bought plots survive migration", m3.plot_count == 16, m3.plot_count)
	var m4 = Meta.new()
	var many: Array = []
	many.resize(99)
	m4.apply_parsed({"farm_wipe_v": 2, "plot_count": 999, "farm_plots": many})
	check("plot_count capped 48", m4.plot_count == 48, m4.plot_count)
	check("plot states trimmed to cap", m4.farm_plots.size() == 48,
		m4.farm_plots.size())
	var m5 = Meta.new()
	m5.apply_parsed({"farm_wipe_v": 2, "plot_count": 2})
	check("plot_count floored at 9", m5.plot_count == 9, m5.plot_count)
	check("fresh spawn nothing: no seeds", m.seeds == 0, m.seeds)
	var m6 = Meta.new()
	m6.apply_parsed({"seeds": 50, "bait": 30, "crop_stock": {"herb": 9},
		"farm_herbs": 9, "plot_count": 30, "gold": 123, "victories": 2})
	check("one-time wipe clears farm inventory",
		m6.seeds == 0 and m6.bait == 0 and m6.crop_stock.is_empty()
		and m6.plot_count == 9)
	check("wipe keeps gold and victories",
		m6.gold == 123 and m6.victories == 2)
	var m7 = Meta.new()
	m7.apply_parsed({"farm_wipe_v": 2, "seeds": 5, "plot_count": 16})
	check("wipe runs once only", m7.seeds == 5 and m7.plot_count == 16)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

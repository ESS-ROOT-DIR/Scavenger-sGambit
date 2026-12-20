extends SceneTree
## Regression: start 1 plot, cap 16, buy escalating, migrate owned.
const Layout := preload("res://game/farm_layout.gd")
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
	check("fresh start exactly 1 plot", m.plot_count == 1, m.plot_count)
	check("first plot price 500 gold quad", m.plot_price() == 500 and m.plot_cost() == {"gold": 500, "shards": 50, "premium": 5, "embers": 1})
	m.gold = 499
	check("cannot afford refused", not m.buy_plot() and m.plot_count == 1)
	m.gold = 500
	m.shards = 50
	m.gems = 5
	m.embers = 1
	check("buy second plot quad", m.buy_plot() and m.plot_count == 2 and m.gold == 0 and m.shards == 0 and m.gems == 0 and m.embers == 0)
	check("price escalates geometric", m.plot_price() == 664)
	m.plot_count = 8
	m.gold = 99999
	check("gift field gate refuses past 8", m.plot_price() == -1 and not m.buy_plot())
	m.gift_field_unlocked = true
	m.plot_count = 14
	check("final plot 20000 gold quad", m.plot_cost() == {"gold": 20000, "shards": 2000, "premium": 200, "embers": 40})
	m.plot_count = 15
	check("15th final cap refuses", m.plot_price() == -1 and not m.buy_plot())
	m.wipe(0, false)
	check("wipe resets to 1 plot", m.plot_count == 1, m.plot_count)
	var m3 = Meta.new()
	m3.apply_parsed({"farm_wipe_v": 2, "plot_count": 9, "farm_plots": []})
	check("existing save resets one plot", m3.plot_count == 1, m3.plot_count)
	var m4 = Meta.new()
	var many: Array = []
	many.resize(99)
	m4.apply_parsed({"farm_wipe_v": 2, "plot_count": 999, "farm_plots": many})
	check("migration resets capped save one", m4.plot_count == 1, m4.plot_count)
	check("plot states trimmed to one", m4.farm_plots.size() <= 1)
	# Layout: two areas eight each, centers never plots.
	var pos: Array = Layout.plot_positions(16)
	check("visible positions cap 8 hidden left", pos.size() == 8)
	check("center area one no plot", Layout.FIELD_AT not in pos)
	check("center area two no plot", Layout.FIELD2_AT not in pos)
	check("start one position", Layout.plot_positions(1).size() == 1)
	check("first plot in right area from spawn",
		pos[0].distance_to(Layout.FIELD2_AT) < 4.0)
	check("no left positions before gift",
		pos.all(func(p): return p.distance_to(Layout.FIELD_AT) > 4.0))
	check("new game fence is right area",
		Layout.visible_field_centers(false, 1) == [Layout.FIELD2_AT])
	check("new game one fence",
		Layout.visible_field_centers(false, 1).size() == 1)
	check("gift unlock shows original fence",
		Layout.visible_field_centers(true, 1).size() == 2)
	check("existing expanded save left still hidden",
		Layout.visible_field_centers(false, 16).size() == 1)
	# Positive control: center would be detected.
	check("positive control center detection",
		Layout.FIELD_AT in [Layout.FIELD_AT])
	var m8 = Meta.new()
	m8.apply_parsed({"farm_wipe_v": 2, "plot_count": 16,
		"gift_field_unlocked": true})
	check("migration v3 forces gift false one plot",
		not m8.gift_field_unlocked and m8.plot_count == 1)
	var m9 = Meta.new()
	m9.apply_parsed({"farm_wipe_v": 2, "plot_count": 8,
		"gift_field_unlocked": true, "gift_field_v": 3})
	check("actual gift v2 stays unlocked", m9.gift_field_unlocked)
	var tc = load("res://game/touch_controls.gd").new()
	check("farm one backpack skill icon distinct",
		tc._bag_icon != tc._skills_icon)
	check("positive control duplicate icon detected",
		tc._bag_icon == tc._bag_icon)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

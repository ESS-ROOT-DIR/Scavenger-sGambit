extends SceneTree
## Rod/bait selection and shop rows pins, positive controls included.
## Separate from test_scaffold.gd on purpose: schema owns that file.
## Run: godot --headless --fixed-fps 60 -s tests/test_fishing_selection.gd

const Gear := preload("res://game/fishing_gear.gd")
const Bait := preload("res://game/fishing_bait.gd")
const Adapter := preload("res://game/fishing_pond_adapter.gd")
const Selection := preload("res://game/fishing_selection.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _full_cast(pond, phase: String = "day") -> Dictionary:
	var started: Dictionary = pond.press_use(phase)
	if not started.get("ok", false):
		return started
	pond.tick(600.0)
	pond.press_use(phase) ## lock the sweep, perfect centre
	for i in 700:
		var event: Dictionary = pond.tick(50.0)
		if str(event.get("event", "")) == "bite":
			var hooked: Dictionary = pond.press_use(phase)
			if str(hooked.get("event", "")) != "fish_on":
				return hooked
			var guard := 0
			var result := {}
			while pond.state() == "reeling" and guard < 900:
				pond.set_holding(not pond.session.struggling
					and pond.session.tension < 85.0)
				result = pond.tick(50.0)
				guard += 1
			if not result.has("fish_id"):
				result["fish_id"] = hooked.get("fish_id", "")
			return result
	return {"ok": false, "event": "never_bit"}

func _init() -> void:
	_test_rows_single_source()
	_test_buy()
	_test_selection_feeds_adapter()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

func _test_rows_single_source() -> void:
	var pond = Adapter.new(5, {"bait_stock": {"worm": 4}})
	var ui = Selection.new(pond)
	var rods: Array = ui.rod_rows({"gold": 5000, "embers": 0}, false)
	var rod_ids: Array = []
	var prices_match := true
	for row in rods:
		rod_ids.append(row.id)
		if row.price_gold != int(Gear.RODS[row.id]["cost_gold"]):
			prices_match = false
	check("rod rows are gear rods at gear prices, single source",
		rod_ids == Gear.ROD_ORDER and prices_match, rods)
	check("rows show owned, buyable, and locked plainly",
		rods[0].owned and rods[0].selected
		and rods[1].can_buy and not rods[1].locked
		and rods[2].locked and rods[2].reason == "needs_furnace",
		rods)
	var baits: Array = ui.bait_rows({"shards": 0, "gold": 30,
		"embers": 3})
	var bait_ids: Array = []
	var bait_prices_match := true
	for row in baits:
		bait_ids.append(row.id)
		if row.price != int(Bait.BAITS[row.id]["price"]) or row.currency != str(Bait.BAITS[row.id]["currency"]):
			bait_prices_match = false
	check("bait rows are bait-table kinds at bait-table prices",
		bait_ids == Bait.ORDER and bait_prices_match, baits)
	check("bait rows carry live adapter stock and affordability",
		baits[1].stock == 4 and baits[1].selected
		and baits[0].can_afford and not baits[1].can_afford
		and not baits[3].can_afford, baits)

func _test_buy() -> void:
	var pond = Adapter.new(5, {"bait_stock": {"worm": 1}})
	var ui = Selection.new(pond)
	var wallet := {"shards": 50, "gold": 2000, "embers": 30}
	var bought: Dictionary = ui.buy_bait("worm", 5, wallet)
	check("positive control: gold buy actually adds stock and spends",
		bought.ok and bought.currency == "gold"
		and bought.spent == 5 * int(Bait.BAITS["worm"]["price"])
		and bought.wallet_after.gold
			== 2000 - 5 * int(Bait.BAITS["worm"]["price"])
		and pond.bait_count("worm") == 6
		and wallet.gold == 2000, bought)
	var lure: Dictionary = ui.buy_bait("koi_lure", 1, wallet)
	check("koi lure still buys with embers, not gold",
		lure.ok and lure.currency == "embers"
		and lure.wallet_after.embers
			== 30 - int(Bait.BAITS["koi_lure"]["price"])
		and pond.bait_count("koi_lure") == 1, lure)
	var broke: Dictionary = ui.buy_bait("worm", 5,
		{"shards": 0, "gold": 3, "embers": 999})
	check("positive control: insufficient gold refuses unchanged",
		not broke.ok and broke.reason == "needs_gold"
		and broke.spent == 0
		and broke.wallet_after.gold == 3
		and pond.bait_count("worm") == 6, broke)
	var rod: Dictionary = ui.buy_rod("reed", wallet, false)
	check("positive control: rod buy spends gold and selects it",
		rod.ok and rod.gold_spent
			== int(Gear.RODS["reed"]["cost_gold"])
		and rod.wallet_after.gold
			== 2000 - int(Gear.RODS["reed"]["cost_gold"])
		and pond.rod_id == "reed", rod)
	var poor: Dictionary = ui.buy_rod("ironwood",
		{"gold": 10, "embers": 0}, true)
	check("insufficient gold refuses, rod unchanged",
		not poor.ok and poor.reason == "needs_gold"
		and poor.wallet_after.gold == 10
		and pond.rod_id == "reed", poor)
	check("furnace gate refuses plainly",
		ui.buy_rod("ironwood", {"gold": 99999, "embers": 0},
			false).reason == "needs_furnace")
	check("unknown rod and bait refuse plainly",
		not ui.buy_rod("ghost", wallet, true).ok
		and not ui.buy_bait("ghost", 1, wallet).ok
		and not ui.select_rod("ghost").ok
		and not ui.select_bait("ghost").ok)

func _test_selection_feeds_adapter() -> void:
	var pond = Adapter.new(11, {"bait_stock": {"worm": 9,
		"koi_lure": 9}})
	var ui = Selection.new(pond)
	var worm_odds := pond.koi_odds("day")
	var picked: Dictionary = ui.select_bait("koi_lure")
	check("positive control: selection actually changes adapter outcome",
		picked.ok and pond.selected_bait == "koi_lure"
		and pond.koi_odds("day") > worm_odds * 3.0, picked)
	var outcome := _full_cast(pond)
	check("cast after selection spends the selected bait",
		str(outcome.get("event", "")) == "caught"
		and outcome.bait_id == "koi_lure"
		and pond.bait_count("koi_lure") == 8
		and pond.bait_count("worm") == 9, outcome)
	check("selecting an unowned rod refuses and changes nothing",
		not ui.select_rod("ironwood").ok
		and ui.select_rod("ironwood").reason == "not_owned"
		and pond.rod_id == "twig")
	ui.buy_rod("reed", {"gold": 1000, "embers": 0}, false)
	check("bought rod selects through to the adapter",
		ui.select_rod("twig").ok and pond.rod_id == "twig"
		and ui.select_rod("reed").ok and pond.rod_id == "reed")
	check("bread selection maps through crumb and back",
		ui.select_bait("bread").ok and pond.selected_bait == "bread"
		and ui.shop.equipped_bait == "crumb")
	var saved: Dictionary = ui.serialize()
	var restored = Selection.new(Adapter.new(12), saved.shop)
	check("serialize roundtrips owned rods",
		restored.shop.owns_rod("reed")
		and restored.pond.rod_id == "reed", saved)

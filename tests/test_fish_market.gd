extends SceneTree
## Fish market sell value pins, positive controls included.
## Separate from test_scaffold.gd on purpose: schema owns that file.
## Run: godot --headless --fixed-fps 60 -s tests/test_fish_market.gd

const Fishing := preload("res://game/fishing.gd")
const Gear := preload("res://game/fishing_gear.gd")
const FishLog := preload("res://game/fish_log.gd")
const Market := preload("res://game/fish_market.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	_test_single_source_prices()
	_test_koi_never_sells()
	_test_quotes()
	_test_featured()
	_test_confirm_and_rows()
	_test_serialize_clean()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

## Prices derive from fish_log meal value and fishing rarity.
func _test_single_source_prices() -> void:
	var formula_match := true
	for fish_id in Fishing.ORDER:
		var expected := 0
		if FishLog.meal_value(fish_id) > 0:
			expected = FishLog.meal_value(fish_id) \
					* Market.EMBERS_PER_MEAL_VALUE \
				+ int(Fishing.FISH[fish_id]["rarity"]) \
					* Market.EMBERS_PER_RARITY
		if Market.sell_price(fish_id) != expected:
			formula_match = false
	check("sell prices derive from fish_log and fishing tables",
		formula_match)
	check("price ladder rises with the fish",
		Market.sell_price("minnow") == 2
		and Market.sell_price("perch") == 2
		and Market.sell_price("carp") == 6
		and Market.sell_price("eel") == 6
		and Market.sell_price("catfish") == 10)
	var sellable: Array = Market.sellable_species()
	var expected_sellable: Array = []
	# Pond order plus the tier-4 epic fish fish_log converts.
	for fish_id in Fishing.ORDER + ["nightmare_pike", "gloom_sturgeon"]:
		if FishLog.meal_value(fish_id) > 0:
			expected_sellable.append(fish_id)
	check("sellable species are exactly what fish_log converts",
		sellable == expected_sellable, sellable)

func _test_koi_never_sells() -> void:
	check("koi price is zero and koi is not sellable",
		Market.sell_price("ember_koi") == 0
		and not Market.sellable("ember_koi"))
	var tiers_unsellable := true
	for tier in Gear.KOI_TIER_ORDER:
		if Market.sellable(tier) or Market.sell_price(tier) != 0:
			tiers_unsellable = false
	check("no koi tier is a sellable species", tiers_unsellable)
	var market = Market.new()
	var quote: Dictionary = market.quote_sell_one({"ember_koi": 3},
		"ember_koi", 3)
	check("koi sell quote refuses by name, trophy rule",
		not quote.ok and quote.reason == "koi_never_sells"
		and quote.embers_gained == 0 and quote.shards_gained == 0, quote)
	var bulk: Dictionary = market.quote_sell({"ember_koi": 2, "minnow": 1})
	check("bulk quote leaves koi in remaining stock",
		bulk.ok and bulk.remaining_stock == {"ember_koi": 2}
		and bulk.sold == {"minnow": 1}, bulk)
	check("confirming a forged koi sale records nothing",
		not market.confirm_sell({"ok": true, "sold": {"ember_koi": 1},
			"embers_gained": 100, "day_number": -1}).ok
		and market.embers_earned_total == 0
		and market.sold_count("ember_koi") == 0)

func _test_quotes() -> void:
	var market = Market.new()
	var stock := {"minnow": 3, "carp": 1, "catfish": 1, "ghost": 2}
	var quote: Dictionary = market.quote_sell(stock)
	check("positive control: bulk quote totals derived prices in embers",
		quote.ok and quote.embers_gained == 3 * 2 + 6 + 10
		and quote.shards_gained == 0, quote)
	check("quote does not mutate the input stock",
		stock == {"minnow": 3, "carp": 1, "catfish": 1, "ghost": 2},
		stock)
	check("unknown stock survives a bulk quote untouched",
		quote.remaining_stock == {"ghost": 2}, quote)
	var one: Dictionary = market.quote_sell_one({"eel": 5}, "eel", 2)
	check("positive control: single quote caps and prices per fish",
		one.ok and one.unit_price == 6 and one.embers_gained == 12
		and market.quote_sell_one({"eel": 1}, "eel", 9).embers_gained == 6,
		one)
	check("selling fish you do not have refuses",
		not market.quote_sell_one({}, "perch").ok
		and market.quote_sell_one({}, "perch").reason == "no_fish")
	check("empty stock quotes nothing",
		not market.quote_sell({}).ok
		and market.quote_sell({}).embers_gained == 0)

func _test_featured() -> void:
	check("featured species is deterministic for a day",
		Market.featured_species(20454) == Market.featured_species(20454))
	var seen := {}
	var koi_featured := false
	for day in range(20000, 20365):
		var featured := Market.featured_species(day)
		seen[featured] = true
		if featured == "ember_koi":
			koi_featured = true
	check("featured rotates across sellable species, never koi",
		seen.size() >= 4 and not koi_featured, seen.keys())
	var day := 20454
	var featured := Market.featured_species(day)
	check("featured species pays double that day only",
		Market.unit_price(featured, day)
			== Market.sell_price(featured) * Market.FEATURED_MULT
		and Market.unit_price(featured, -1) == Market.sell_price(featured))
	var market = Market.new()
	var quote: Dictionary = market.quote_sell({featured: 2}, day)
	check("positive control: featured bonus lands in the quote",
		quote.ok and quote.featured_species == featured
		and quote.embers_gained
			== 2 * Market.sell_price(featured) * Market.FEATURED_MULT,
		quote)

func _test_confirm_and_rows() -> void:
	var market = Market.new()
	var quote: Dictionary = market.quote_sell({"perch": 2, "eel": 1})
	var confirmed: Dictionary = market.confirm_sell(quote)
	check("positive control: confirm records sale and ember total",
		confirmed.ok and confirmed.embers_gained == 10
		and confirmed.shards_gained == 0
		and market.sold_count("perch") == 2
		and market.sold_count("eel") == 1
		and market.embers_earned_total == 10
		and market.sales_total == 1, confirmed)
	check("inflated quote total records nothing",
		not market.confirm_sell({"ok": true, "sold": {"perch": 1},
			"embers_gained": 999, "day_number": -1}).ok
		and market.embers_earned_total == 10)
	var rows: Array = market.market_rows({"perch": 4, "ember_koi": 1})
	var ids: Array = []
	for row in rows:
		ids.append(row.id)
	check("market rows follow pond order, koi included as trophy",
		ids == Fishing.ORDER, ids)
	var perch_row: Dictionary = rows[Fishing.ORDER.find("perch")]
	var koi_row: Dictionary = rows[Fishing.ORDER.find("ember_koi")]
	check("sellable row carries price, stock, and lifetime sold",
		perch_row.sellable and perch_row.unit_price == 2
		and perch_row.stock == 4 and perch_row.sold_total == 2, perch_row)
	check("koi row is present but never sellable",
		not koi_row.sellable and koi_row.reason == "koi_never_sells"
		and koi_row.unit_price == 0, koi_row)

func _test_serialize_clean() -> void:
	var market = Market.new()
	market.confirm_sell(market.quote_sell({"catfish": 1}))
	var restored = Market.new()
	restored.apply_parsed(market.serialize())
	check("serialize roundtrips sale records",
		restored.sold_count("catfish") == 1
		and restored.embers_earned_total == 10
		and restored.sales_total == 1, market.serialize())
	var dirty = Market.new()
	dirty.apply_parsed({"sold_counts": {"minnow": 2.9, "ember_koi": 5,
			"ghost": 3, "eel": -1},
		"embers_earned_total": -50, "sales_total": "many"})
	check("clean drops koi, unknown, and negative sale records",
		dirty.sold_count("minnow") == 2
		and dirty.sold_count("ember_koi") == 0
		and dirty.embers_earned_total == 0 and dirty.sales_total == 0,
		dirty.serialize())
	var blank = Market.new()
	blank.apply_parsed("not a dictionary")
	check("non-dictionary save cleans to an empty market record",
		blank.embers_earned_total == 0 and blank.sales_total == 0
		and blank.sold_count("minnow") == 0)

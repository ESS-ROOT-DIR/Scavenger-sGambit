extends SceneTree
## Round178 inventory slice: shared item/inventory/
## plugin byte-identical to catalog and mirror,
## catalog-only bag_ui/drops/loot_table/pickup
## deliberately omitted (no shipped surface; bag_ui
## Sell cell would break manual farm-shop selling).
## Pins shipped law exact: bag 40 stacks, stack 99,
## no auto-selling, material bank and shop sell exact.
## Run: godot --headless -s tests/test_inventory_round178.gd
const Inventory := preload(
	"res://addons/inventory/inventory.gd")
const Item := preload("res://addons/inventory/item.gd")
const Meta := preload("res://game/meta.gd")
const RunEconomy := preload(
	"res://game/run_economy.gd")

var passes := 0
var failures := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)

func _item(id: String, value: int = 1) -> Resource:
	var it: Resource = Item.new()
	it.id = id
	it.title = id
	it.value = value
	return it

func _init() -> void:
	# Stack 99: item default, no shipped override.
	check("item max_stack default 99",
		int(Item.new().max_stack) == 99)
	var dir := DirAccess.open("res://data/items")
	var tres_count := 0
	var overrides := 0
	var heal_pickups := 0
	for f in dir.get_files():
		if not f.ends_with(".tres"):
			continue
		tres_count += 1
		var src := FileAccess.get_file_as_string(
			"res://data/items/" + f)
		if "max_stack" in src:
			overrides += 1
		if "heal_on_pickup = true" in src:
			heal_pickups += 1
	check("shipped items all stack 99, none heal on pickup",
		tres_count == 38 and overrides == 0
		and heal_pickups == 0,
		[tres_count, overrides, heal_pickups])

	# Bag 40 stacks, stack 99 math exact.
	var bag: Node = Inventory.new()
	bag.max_slots = 40
	var wood := _item("wood")
	check("99 fills one stack",
		bag.add(wood, 99) == 0 and bag.slots_used() == 1
		and bag.space_left() == 39,
		[bag.count("wood"), bag.slots_used()])
	check("100th spills to second stack",
		bag.add(wood, 1) == 0 and bag.slots_used() == 2)
	var fill_ok := true
	for i in 38:
		if bag.add(_item("mat_%d" % i), 99) != 0:
			fill_ok = false
	check("40 stacks full exact",
		fill_ok and bag.slots_used() == 40
		and bag.space_left() == 0,
		bag.slots_used())
	check("41st stack refused as leftover, nothing eaten",
		bag.add(_item("one_too_many"), 5) == 5
		and bag.count("one_too_many") == 0)
	check("partial stack top-up fits in full bag",
		bag.add(wood, 98) == 0
		and bag.count("wood") == 198
		and bag.add(wood, 1) == 1,
		bag.count("wood"))
	check("can_fit and can_fit_all agree at cap",
		not bag.can_fit(_item("new_id"), 1)
		and not bag.can_fit_all([[_item("new_id"), 1]])
		and bag.can_fit_all([]))
	bag.free()

	# Main call sites: player and rival both 40.
	var main_src := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("BAG_MAX_SLOTS 40 player and rival",
		"const BAG_MAX_SLOTS := 40" in main_src
		and "_bag.max_slots = BAG_MAX_SLOTS" in main_src
		and "body.bag.max_slots = BAG_MAX_SLOTS"
			in main_src)

	# inventory.sell exact, and no shipped call site:
	# selling is manual at the farm shop only.
	var sell_bag: Node = Inventory.new()
	sell_bag.max_slots = 40
	sell_bag.add(_item("mithril", 4), 10)
	var sold_rows: Array = []
	sell_bag.sold.connect(
		func(id: String, amount: int, value: int) -> void:
			sold_rows.append([id, amount, value]))
	check("sell pays exact value whole",
		sell_bag.sell("mithril", 3)
		and sell_bag.count("mithril") == 7
		and sold_rows == [["mithril", 3, 4 * 3]],
		sold_rows)
	check("sell refuses oversell zero negative orphan",
		not sell_bag.sell("mithril", 99)
		and not sell_bag.sell("mithril", 0)
		and not sell_bag.sell("mithril", -1)
		and not sell_bag.sell("ghost", 1)
		and sell_bag.count("mithril") == 7)
	sell_bag.free()
	var sell_calls := 0
	for base in ["res://game", "res://addons"]:
		var stack: Array = [base]
		while not stack.is_empty():
			var path: String = stack.pop_back()
			var d := DirAccess.open(path)
			if d == null:
				continue
			for sub in d.get_directories():
				stack.append(path + "/" + sub)
			for f in d.get_files():
				if f.ends_with(".gd") and ".sell(" in \
						FileAccess.get_file_as_string(
							path + "/" + f):
					sell_calls += 1
	check("no shipped inventory.sell call site",
		sell_calls == 0, sell_calls)

	# No auto-selling; bank then manual sell exact.
	check("convert_home pays zero, won or dead",
		RunEconomy.convert_home(
			[{"tier": 5, "count": 9}], true) == 0
		and RunEconomy.convert_home(
			[{"tier": 5, "count": 9}], false) == 0)
	var m: RefCounted = Meta.new()
	m.wipe(7, false)
	var banked: int = m.bank_materials(
		{"wood": 10, "mithril": 2, "bogus_item": 5,
			"stone": -3})
	check("bank keeps known materials only",
		banked == 12
		and int(m.material_bank.get("wood", 0)) == 10
		and int(m.material_bank.get("mithril", 0)) == 2
		and not m.material_bank.has("bogus_item")
		and not m.material_bank.has("stone"),
		[banked, m.material_bank])
	var catalog: Array = RunEconomy.sell_catalog(
		m.material_bank)
	var prices := {}
	for entry in catalog:
		prices[str(entry.get("id", ""))] = [
			int(entry.get("sell_price", -1)),
			int(entry.get("buy_price", -1))]
	check("shop sell catalog exact tier prices",
		prices.get("wood") == [1, 2]
		and prices.get("mithril") == [4, 8]
		and catalog.size() == 2, prices)
	var gold0: int = m.gold
	check("manual sell exact, oversell moves nothing",
		m.sell_material("mithril", 2) == 8
		and m.gold == gold0 + 8
		and not m.material_bank.has("mithril")
		and m.sell_material("wood", 99) == 0
		and m.sell_material("wood", 0) == 0
		and int(m.material_bank.get("wood", 0)) == 10
		and m.gold == gold0 + 8,
		[m.gold, m.material_bank])
	var farm_src := FileAccess.get_file_as_string(
		"res://game/farm.gd")
	check("farm shop manual sell surface exact",
		"SellMaterialsButton" in farm_src
		and "RunEconomy.sell_catalog(" in farm_src
		and '"allow_buy": false' in farm_src
		and '"inventory": meta.material_bank' in farm_src)

	# Catalog-only modules omitted, no dead code.
	var omitted_ok := true
	for f in ["bag_ui.gd", "drops.gd", "loot_table.gd",
			"pickup.gd"]:
		if FileAccess.file_exists(
				"res://addons/inventory/" + f):
			omitted_ok = false
	check("bag_ui drops loot_table pickup omitted",
		omitted_ok)
	check("no pickup_finder wired in game",
		not "pickup_finder" in main_src)

	print("passes: ", passes, " failures: ", failures)
	quit(1 if failures > 0 else 0)

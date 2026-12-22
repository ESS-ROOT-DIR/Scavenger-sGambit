extends SceneTree
## Round one hundred thirty-eight (Micheal
## 2026-12-22 18:11 EST): bank materials at act
## win, shop upgrade, manual sell interface,
## Spike import, same button icon. Materials
## bank home instead of auto-selling; the farm
## shop sells them by hand through the vendored
## shop_assist standard, exact total, paid whole.
const Meta := preload("res://game/meta.gd")
const RunEconomy := preload(
	"res://game/run_economy.gd")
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
func _init() -> void:
	var m: RefCounted = Meta.new()
	m.wipe(7, false)
	check("bank starts empty",
		m.material_bank.is_empty(), m.material_bank)
	m.bank_materials({"wood": 10, "mithril": 2,
		"bogus_item": 5, "stone": -3})
	check("bank keeps known materials only",
		int(m.material_bank.get("wood", 0)) == 10
		and int(m.material_bank.get("mithril", 0)) == 2
		and not m.material_bank.has("bogus_item")
		and not m.material_bank.has("stone"),
		m.material_bank)
	var catalog: Array = RunEconomy.sell_catalog(
		m.material_bank)
	var wood: Dictionary = {}
	var mithril: Dictionary = {}
	for entry in catalog:
		if str(entry.get("id", "")) == "wood":
			wood = entry
		if str(entry.get("id", "")) == "mithril":
			mithril = entry
	check("sell catalog prices by tier",
		int(wood.get("sell_price", -1)) == 1
		and int(mithril.get("sell_price", -1)) == 4
		and str(wood.get("name", "")) == "Wood",
		catalog)
	var gold0: int = m.gold
	var paid: int = m.sell_material("wood", 4)
	check("manual sell pays exact whole",
		paid == 4 and m.gold == gold0 + 4
		and int(m.material_bank.get("wood", 0)) == 6,
		[paid, m.gold, m.material_bank])
	check("oversell refused, nothing moves",
		m.sell_material("wood", 99) == 0
		and int(m.material_bank.get("wood", 0)) == 6
		and m.gold == gold0 + 4)
	# Persistence round trip + wipe clears.
	var m2: RefCounted = Meta.new()
	m2.apply_parsed(m.to_dict(), 7)
	check("bank persists",
		int(m2.material_bank.get("wood", 0)) == 6
		and int(m2.material_bank.get("mithril", 0)) == 2,
		m2.material_bank)
	m2.wipe(8, false)
	check("new game clears bank",
		m2.material_bank.is_empty())
	# Spike import vendored verbatim + wired.
	var vendored := FileAccess.get_file_as_string(
		"res://addons/shop_assist/shop_assist.gd")
	check("shop assist vendored",
		"class_name ShopAssist" in vendored
		and "static func install" in vendored)
	var farm_src := FileAccess.get_file_as_string(
		"res://game/farm.gd")
	check("sell button same shop icon",
		"SellMaterialsButton" in farm_src
		and "🛒 Sell materials" in farm_src)
	check("sell interface installs shop assist",
		"ShopAssistAddon.install" in farm_src
		and "\"allow_buy\": false" in farm_src)
	var main_src := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("act win banks materials",
		"bank_materials" in main_src
		and not ("materials sold for" in main_src))
	print("passes: ", passes,
		" failures: ", failures)
	quit(1 if failures > 0 else 0)

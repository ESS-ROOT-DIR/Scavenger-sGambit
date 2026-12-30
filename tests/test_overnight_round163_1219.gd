extends SceneTree
## Round one hundred sixty-three (Micheal 2026-12-29):
## Scavenger alignment slice three. shop_assist and
## atomic_json re-sync byte-identical from the clean
## catalog. Junk guards land; the farm Sell materials
## shape (sell-only, bank mutated in place, credit_fn
## exact gold, refunds) and save/settings persistence
## through the addons/save shim stay pinned.
const ShopAssist := preload(
	"res://addons/shop_assist/shop_assist.gd")
const AtomicJson := preload(
	"res://addons/save/atomic_json.gd")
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

func _farm_shop(bank: Dictionary,
		credit: Dictionary) -> Control:
	var host := Control.new()
	root.add_child(host)
	return ShopAssist.install(host, {
		"title": "🛒 Sell materials",
		"catalog": RunEconomy.sell_catalog(bank),
		"balances": {"gold": 321},
		"inventory": bank,
		"allow_buy": false,
		"currencies": [{"id": "gold",
			"name": "Gold"}],
		"credit_fn": func(_c: String,
				amount: int) -> bool:
			credit["gold"] = int(
				credit.get("gold", 0)) + amount
			return true,
	})

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	# --- shop settled: farm Sell materials shape ---
	var bank := {"wood": 42, "iron_ore": 9,
		"mithril": 3, "heartwood": 2}
	var credit := {}
	var shop: Control = _farm_shop(bank, credit)
	check("sell-only mode, buy tab hidden",
		shop._mode == "sell"
		and not shop._buy_tab.visible
		and shop._sell_tab.visible)
	check("shipped prices whole tier 1/2/4",
		shop.sell_price_of("wood") == 1
		and shop.sell_price_of("iron_ore") == 2
		and shop.sell_price_of("mithril") == 4
		and shop.buy_price_of("wood") == 2)
	var sold: Array = []
	shop.item_sold.connect(
		func(id: String, qty: int, total: int,
				cur: String) -> void:
			sold.append([id, qty, total, cur]))
	var r: Dictionary = shop.try_sell("wood", 10)
	check("sell mutates bank in place, exact gold",
		bool(r["ok"]) and int(r["total"]) == 10
		and int(bank["wood"]) == 32
		and int(credit.get("gold", 0)) == 10
		and sold == [["wood", 10, 10, "gold"]],
		str([r, bank, credit, sold]))
	r = shop.try_sell("heartwood", 2)
	check("sell all heartwood exact total",
		bool(r["ok"]) and int(r["total"]) == 8
		and int(bank["heartwood"]) == 0
		and int(credit["gold"]) == 18)
	r = shop.try_sell("wood", 999)
	check("oversell refused, bank and gold untouched",
		not bool(r["ok"])
		and str(r["reason"]) == "none_owned"
		and int(bank["wood"]) == 32
		and int(credit["gold"]) == 18)
	r = shop.try_buy("wood", 1)
	check("buy refused sell-only",
		not bool(r["ok"])
		and str(r["reason"]) == "buy_disabled"
		and int(bank["wood"]) == 32)
	shop.select("wood")
	shop.set_qty(999)
	check("qty clamps to owned, confirm lit",
		shop._qty == 32
		and not shop._confirm.disabled)
	shop.select("heartwood")
	shop.set_qty(1)
	check("confirm dark when none owned",
		shop._confirm.disabled)
	# Refund: credit refusal gives the goods back.
	var bank2 := {"wood": 5}
	var host2 := Control.new()
	root.add_child(host2)
	var shop2: Control = ShopAssist.install(host2, {
		"catalog": RunEconomy.sell_catalog(bank2),
		"balances": {"gold": 0},
		"inventory": bank2,
		"allow_buy": false,
		"credit_fn": func(_c: String,
				_a: int) -> bool: return false,
	})
	r = shop2.try_sell("wood", 3)
	check("credit refused refunds goods",
		not bool(r["ok"])
		and str(r["reason"]) == "credit_refused"
		and int(bank2["wood"]) == 5)
	# --- atomic settled: shim persistence shape ---
	var path := "user://round163_atomic.json"
	var wrote: bool = AtomicJson.write(path,
		{"gold": 321, "bank": {"wood": 42},
			"flags": [true, false]})
	var back: Dictionary = AtomicJson.read(path)
	check("write/read roundtrip nested",
		wrote and int(back.get("gold", 0)) == 321
		and int(back["bank"]["wood"]) == 42
		and back["flags"] == [true, false],
		str(back))
	check("tab indent creator shape roundtrips",
		AtomicJson.write(path, {"a": 1}, "\t")
		and int(AtomicJson.read(path)
			.get("a", 0)) == 1)
	# A save written before the sync (plain JSON text,
	# padded keys verbatim) loads after it.
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(
		'{" data ": {"gold": 7}, "version": 3}')
	f.close()
	var pre: Dictionary = AtomicJson.read(path)
	check("pre-sync save loads, padded keys verbatim",
		pre.has(" data ")
		and int(pre[" data "]["gold"]) == 7
		and int(pre["version"]) == 3, str(pre))
	f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string("not json at all!!")
	f.close()
	check("corrupt save falls back empty",
		AtomicJson.read(path) == {})
	f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string("[1, 2, 3]")
	f.close()
	check("non-dict save falls back empty",
		AtomicJson.read(path) == {})
	check("missing save falls back empty",
		AtomicJson.read(
			"user://round163_missing.json") == {})
	# --- junk gates: the counted reds pre-sync ---
	check("shop entry points take Variant",
		_takes_variant(ShopAssist, "install")
		and _takes_variant(ShopAssist, "try_sell"))
	check("atomic entry points take Variant",
		_takes_variant(
			load("res://addons/atomic_json/"
				+ "atomic_json.gd"), "write")
		and _takes_variant(
			load("res://addons/atomic_json/"
				+ "atomic_json.gd"), "read"))
	if _takes_variant(ShopAssist, "install"):
		var api: Variant = ShopAssist
		var junk_bank := {" wood ": 5}
		var host3 := Control.new()
		root.add_child(host3)
		var shop3: Control = api.install(host3, {
			"title": 42,
			"catalog": [
				{"id": "wood", "name": "Wood",
					"sell_price": "3",
					"buy_price": true},
				"junk row",
				{"id": "", "sell_price": 9}],
			"balances": {"gold": "50"},
			"inventory": junk_bank,
			"allow_buy": "yes",
			"sell_fraction": NAN,
			"credit_fn": func(_only: String) -> bool:
				return false,
		})
		check("junk title/prices read shipped",
			shop3._title() == "Shop"
			and shop3.sell_price_of("wood") == 3
			and shop3.buy_price_of("wood") == 0
			and shop3.catalog().size() == 1)
		check("padded inventory key owned in place",
			shop3.owned("wood") == 5
			and shop3.balance("gold") == 50)
		r = shop3.try_sell("wood", "2")
		check("string qty sells, wrong-arity hook "
				+ "ignored, padded key mutated",
			bool(r["ok"]) and int(r["total"]) == 6
			and int(junk_bank[" wood "]) == 3
			and shop3.balance("gold") == 56,
			str([r, junk_bank]))
		r = shop3.try_sell("wood", NAN)
		check("NaN qty refused, nothing moves",
			not bool(r["ok"])
			and int(junk_bank[" wood "]) == 3)
		var orphan: Control = api.install(
			"not a node", "not a config")
		check("junk install/config inert",
			orphan != null
			and orphan.catalog().is_empty())
	if _takes_variant(load(
			"res://addons/atomic_json/"
			+ "atomic_json.gd"), "write"):
		var aj: Variant = AtomicJson
		check("StringName path and keys land",
			aj.write(StringName(path),
				{&"k": &"v"})
			and aj.read(path) == {"k": "v"})
		check("numeric path and junk data refused",
			not aj.write(123, {"a": 1})
			and not aj.write(path, "junk")
			and aj.read(123) == {})
		check("numeric indent lands as spaces",
			aj.write(path, {"a": 1}, 2)
			and int(aj.read(path).get("a", 0)) == 1)
		var bf := FileAccess.open(
			path, FileAccess.WRITE)
		bf.store_string(char(0xFEFF)
			+ '{"gold": 9}')
		bf.close()
		check("BOM save loads",
			int(aj.read(path).get("gold", 0)) == 9)
	print("round163: %d PASS, %d FAIL"
		% [passes, failures])
	quit(1 if failures > 0 else 0)

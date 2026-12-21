extends RefCounted
## Rod/bait selection and bait shop rows for the farm UI, one call
## when Claude wires the pond. Pure caller-applies: rows are data,
## buys return wallet_after for the caller to apply to meta, and
## selection feeds the pond adapter directly so the next cast uses
## what the player picked.
##
## Ids and prices single-sourced: rods and gold costs from
## fishing_gear.gd through fishing_shop.gd, bait kinds and ember
## prices from fishing_bait.gd. No price is restated here, pinned
## in tests/test_fishing_selection.gd.
##
## Rods gold + premium, never embers (Micheal
## 2026-12-21); everyday bait gold, koi lure embers.
## Wallet is {shards, gold, embers, gems}.

const Gear := preload("res://game/fishing_gear.gd")
const Shop := preload("res://game/fishing_shop.gd")
const Bait := preload("res://game/fishing_bait.gd")

const VERSION := 1

var shop
var pond ## fishing_pond_adapter instance, may be null in tests

func _init(pond_adapter = null, saved_shop: Dictionary = {}) -> void:
	pond = pond_adapter
	shop = Shop.new()
	if not saved_shop.is_empty():
		shop.apply_parsed(saved_shop)
	if pond != null:
		pond.select_rod(shop.equipped_rod)
		pond.select_bait(_adapter_bait(shop.equipped_bait))

## Shop bait ids are gear ids; adapter bait ids are bait-table ids.
## Bread is crumb. Everything else shares its id.
static func _adapter_bait(shop_bait_id: String) -> String:
	return "bread" if shop_bait_id == "crumb" else shop_bait_id

static func _shop_bait(adapter_bait_id: String) -> String:
	return "crumb" if adapter_bait_id == "bread" else adapter_bait_id

## Rod rows for UI: owned, locked with reason, price, selected.
func rod_rows(wallet: Dictionary, furnace_built: bool) -> Array:
	var rows: Array = shop.rod_rows(
		maxi(int(wallet.get("gold", 0)), 0), furnace_built,
		maxi(int(wallet.get("gems", 0)), 0))
	for row in rows:
		row["selected"] = pond != null and pond.rod_id == row["id"]
		row["locked"] = not bool(row["owned"]) \
			and not bool(row["can_buy"])
		row["price_gold"] = int(row["cost_gold"])
		row["price_premium"] = int(row["cost_premium"])
	return rows

## Bait rows for UI: all four kinds, price and currency, live
## stock from the pond adapter (the stock owner).
func bait_rows(wallet: Dictionary) -> Array:
	var out: Array = []
	for bait_id in Bait.ORDER:
		var currency := str(Bait.BAITS[bait_id]["currency"])
		var price := int(Bait.BAITS[bait_id]["price"])
		out.append({"id": bait_id,
			"title": str(Bait.BAITS[bait_id]["title"]),
			"currency": currency, "price": price,
			"source": str(Bait.BAITS[bait_id]["source"]),
			"stock": pond.bait_count(bait_id) if pond != null else 0,
			"selected": pond != null \
				and pond.selected_bait == bait_id,
			"can_afford": maxi(int(wallet.get(currency, 0)), 0)
				>= price})
	return out

## Buy a rod. Verdict through the shop, caller applies
## wallet_after to meta. Refusals change nothing.
func buy_rod(rod_id: String, wallet: Dictionary,
		furnace_built: bool) -> Dictionary:
	var gold := maxi(int(wallet.get("gold", 0)), 0)
	var verdict: Dictionary = shop.purchase_verdict(rod_id, gold,
		furnace_built, maxi(int(wallet.get("gems", 0)), 0))
	if not bool(verdict.get("ok", false)):
		return {"ok": false, "reason": str(verdict.get("reason", "")),
			"rod_id": rod_id, "gold_spent": 0, "premium_spent": 0,
			"wallet_after": wallet.duplicate(),
			"message": _rod_refusal(rod_id,
				str(verdict.get("reason", "")))}
	var confirmed: Dictionary = shop.confirm_purchase(rod_id)
	if not bool(confirmed.get("ok", false)):
		return {"ok": false, "reason": str(confirmed.get("reason", "")),
			"rod_id": rod_id, "gold_spent": 0, "premium_spent": 0,
			"wallet_after": wallet.duplicate(), "message": ""}
	if pond != null:
		pond.select_rod(rod_id)
	var after := wallet.duplicate()
	after["gold"] = int(verdict["gold_after"])
	after["gems"] = int(verdict["premium_after"])
	return {"ok": true, "reason": "", "rod_id": rod_id,
		"gold_spent": int(verdict["cost_gold"]),
		"premium_spent": int(verdict["cost_premium"]),
		"wallet_after": after, "selected_rod": rod_id,
		"message": "Bought %s" % str(Gear.RODS[rod_id]["title"])}

## Buy bait in its own currency: gold for everyday bait, embers
## for the koi lure. Stock lands in the pond adapter, caller
## applies wallet_after. Insufficient funds refuses unchanged.
func buy_bait(bait_id: String, count: int,
		wallet: Dictionary) -> Dictionary:
	if not Bait.bait_ok(bait_id):
		return {"ok": false, "reason": "unknown_bait",
			"bait_id": bait_id, "spent": 0, "currency": "",
			"wallet_after": wallet.duplicate(),
			"stock": pond.bait_count(bait_id) if pond != null else 0,
			"message": ""}
	var currency := str(Bait.BAITS[bait_id]["currency"])
	var n := maxi(count, 0)
	var price := int(Bait.BAITS[bait_id]["price"]) * n
	var funds := maxi(int(wallet.get(currency, 0)), 0)
	if n == 0 or funds < price:
		return {"ok": false,
			"reason": "needs_" + currency if n > 0 else "no_count",
			"bait_id": bait_id, "spent": 0, "currency": currency,
			"wallet_after": wallet.duplicate(),
			"stock": pond.bait_count(bait_id) if pond != null else 0,
			"message": "Need %d %s" % [price, currency]
				if n > 0 else ""}
	# Stock cap: never charge for bait that cannot land.
	if pond != null and pond.bait_count(bait_id) + n > Bait.STOCK_CAP:
		return {"ok": false, "reason": "stock_full",
			"bait_id": bait_id, "spent": 0, "currency": currency,
			"wallet_after": wallet.duplicate(),
			"stock": pond.bait_count(bait_id),
			"message": "Bait stock full. Spend some first."}
	if pond != null:
		pond.bait_stock.add(bait_id, n)
	var after := wallet.duplicate()
	after[currency] = funds - price
	return {"ok": true, "reason": "", "bait_id": bait_id,
		"count": n, "spent": price, "currency": currency,
		"wallet_after": after,
		"stock": pond.bait_count(bait_id) if pond != null else n,
		"message": "Bought %d %s for %d %s" % [n,
			str(Bait.BAITS[bait_id]["title"]), price, currency]}

## Select an owned rod; feeds the adapter so the next cast uses it.
func select_rod(rod_id: String) -> Dictionary:
	var equipped: Dictionary = shop.equip_rod(rod_id)
	if not bool(equipped.get("ok", false)):
		return {"ok": false, "reason": str(equipped.get("reason", "")),
			"rod_id": rod_id,
			"message": _rod_refusal(rod_id,
				str(equipped.get("reason", "")))}
	if pond != null:
		pond.select_rod(rod_id)
	return {"ok": true, "reason": "", "rod_id": rod_id,
		"selected_rod": rod_id,
		"message": "Holding %s" % str(Gear.RODS[rod_id]["title"])}

## Select bait, zero stock allowed; the cast gate refuses later.
func select_bait(bait_id: String) -> Dictionary:
	if not Bait.bait_ok(bait_id):
		return {"ok": false, "reason": "unknown_bait",
			"bait_id": bait_id, "message": ""}
	# Shop equip covers gear baits; koi lure lives past the shop.
	if Gear.bait_ok(_shop_bait(bait_id)):
		shop.equip_bait(_shop_bait(bait_id))
	if pond != null:
		pond.select_bait(bait_id)
	return {"ok": true, "reason": "", "bait_id": bait_id,
		"selected_bait": bait_id,
		"stock": pond.bait_count(bait_id) if pond != null else 0,
		"message": "Bait: %s" % str(Bait.BAITS[bait_id]["title"])}

func _rod_refusal(rod_id: String, reason: String) -> String:
	if not Gear.rod_ok(rod_id):
		return ""
	match reason:
		"owned":
			return "Already own %s" % str(Gear.RODS[rod_id]["title"])
		"not_owned":
			return "Buy %s first" % str(Gear.RODS[rod_id]["title"])
		"needs_furnace":
			return "%s needs the furnace" \
				% str(Gear.RODS[rod_id]["title"])
		"needs_gold":
			return "Need %d gold" \
				% int(Gear.RODS[rod_id]["cost_gold"])
	return ""

func serialize() -> Dictionary:
	return {"version": VERSION, "shop": shop.serialize()}

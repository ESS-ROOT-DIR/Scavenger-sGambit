extends RefCounted
## The wallet: balances, ownership, boosts, and a ledger. Wired in
## the gym: gold is the coin balance, ShopUI spends it, stock drains
## to the bag, and the save slot carries to_dict(). No ad SDK or
## billing wiring yet; those buttons announce instead of faking.
## Nothing here knows about bodies, bags, ads, or Play Billing.
##
## What the code actually guarantees today:
## - Balances never go negative; a spend either happens whole or not.
## - The ledger records currency earns and spends, plus one zero
##   row per paid grant. Item, cosmetic, unlock, slot, and boost
##   grants, dynamic reward payouts, and take_stock() are NOT
##   recorded, so flow_summary() sees currency flow only.
## - A purchase validates grant shapes before spending, but it is
##   not fully atomic: the price is spent before grants apply, a
##   cap-clipped currency grant keeps the full price, and an offer
##   with no grants or a negative price passes the gate.
## - Real-money offers refuse purchase(). grant_paid() grants once
##   per receipt id, but it never checks that the offer has an
##   iap_sku, so any receipt id grants a free or currency offer.
##   The caller must confirm the purchase and the sku itself.
## - Reward claims are capped and cooled down per placement. An
##   impression id grants once only when a non-empty ref is passed;
##   an empty ref skips the once check, and receipts and impression
##   ids share one namespace.
## - Item grants land in stock; the game drains stock into the bag
##   with take_stock(), so a grant is never lost because nobody was
##   listening to a signal.

const Grant := preload("res://addons/economy/grant.gd")

signal balance_changed(currency_id: String, balance: int)
signal granted(grant: Dictionary, source: String)
signal purchased(offer_id: String)

var _currencies := {}   # id -> currency resource
var _balances := {}     # id -> int
var _owned := {}        # cosmetic/unlock/slot id -> count (permanent)
var _stock := {}        # item id -> count waiting for the bag
var _boosts := {}       # boost id -> expiry unix time
var _ledger: Array = [] # currency earn/spend rows plus zero iap rows, oldest first
var _receipts := {}     # receipt/impression id -> true, granted once
var _claims := {}       # placement id -> {"day": String, "count": int, "last": int}
var _seq := 0

func setup(currencies: Array) -> void:
	for c in currencies:
		_currencies[c.id] = c
		if not _balances.has(c.id):
			_balances[c.id] = 0

func balance(currency_id: String) -> int:
	return int(_balances.get(currency_id, 0))

func owned(id: String) -> int:
	return int(_owned.get(id, 0))

func stock(id: String) -> int:
	return int(_stock.get(id, 0))

## Drain item stock into the game's bag. Returns how many moved.
func take_stock(id: String, amount: int = -1) -> int:
	var have := stock(id)
	var moved := have if amount < 0 else mini(amount, have)
	if moved > 0:
		_stock[id] = have - moved
		if _stock[id] == 0:
			_stock.erase(id)
	return moved

func boost_active(id: String, now: int) -> bool:
	return int(_boosts.get(id, 0)) > now

func ledger() -> Array:
	return _ledger.duplicate(true)

## Faucet and sink totals per currency, from the ledger. The health
## numbers economy design runs on: sink-to-faucet ratio near or
## above 1 means the currency holds value; faucets far above sinks
## means inflation and prices that stop meaning anything. Balance
## over daily sink is days-of-currency-on-hand. Tune from these,
## not from vibes.
func flow_summary() -> Dictionary:
	var out := {}
	for e in _ledger:
		var cid := str(e["currency"])
		if cid == "":
			continue
		if not out.has(cid):
			out[cid] = {"faucet": 0, "sink": 0, "balance": balance(cid)}
		if int(e["delta"]) > 0:
			out[cid]["faucet"] += int(e["delta"])
		else:
			out[cid]["sink"] += -int(e["delta"])
	for cid in out:
		var faucet := int(out[cid]["faucet"])
		out[cid]["sink_to_faucet"] = float(out[cid]["sink"]) / float(faucet) if faucet > 0 else 0.0
	return out

## Mint currency from play or a reward. Source is a short tag the
## ledger keeps forever: "sell", "damage_pool", "ad", "milestone",
## "iap". Returns how much actually landed (less than asked only
## when a balance cap clipped it, which paid currency never has).
func earn(currency_id: String, amount: int, source: String, ref: String = "") -> int:
	if amount <= 0 or not _currencies.has(currency_id):
		return 0
	var cap := int(_currencies[currency_id].max_balance)
	var landed := amount
	if cap > 0:
		landed = clampi(cap - balance(currency_id), 0, amount)
	if landed <= 0:
		return 0
	_balances[currency_id] = balance(currency_id) + landed
	_record("earn", source, currency_id, landed, ref)
	balance_changed.emit(currency_id, balance(currency_id))
	return landed

## Spend currency. Whole or nothing; false leaves the wallet untouched.
func spend(currency_id: String, amount: int, source: String, ref: String = "") -> bool:
	if amount < 0 or not _currencies.has(currency_id):
		return false
	if amount == 0:
		return true
	if balance(currency_id) < amount:
		return false
	_balances[currency_id] = balance(currency_id) - amount
	_record("spend", source, currency_id, -amount, ref)
	balance_changed.emit(currency_id, balance(currency_id))
	return true

## Buy a currency-priced or free offer. Returns {"ok": bool,
## "reason": String}. Real-money offers refuse here on purpose.
func purchase(offer: Resource, now: int = 0) -> Dictionary:
	var gate := _offer_gate(offer)
	if gate != "":
		return {"ok": false, "reason": gate}
	if str(offer.iap_sku) != "":
		return {"ok": false, "reason": "real-money offer; use grant_paid after store confirmation"}
	if int(offer.price_amount) > 0 and not spend(
			str(offer.price_currency), int(offer.price_amount), "shop", str(offer.id)):
		return {"ok": false, "reason": "cannot afford"}
	_apply_offer(offer, "shop", now)
	return {"ok": true, "reason": ""}

## Grant an offer the caller says Play Billing confirmed. There is
## no billing caller yet, and this never checks offer.iap_sku: any
## fresh receipt id grants any offer, including a free one. The
## receipt id makes it idempotent: a redelivered or replayed receipt
## grants nothing the second time.
func grant_paid(offer: Resource, receipt_id: String, now: int = 0) -> Dictionary:
	if receipt_id == "":
		return {"ok": false, "reason": "no receipt id"}
	if _receipts.has(receipt_id):
		return {"ok": false, "reason": "receipt already granted"}
	var gate := _offer_gate(offer)
	if gate != "":
		return {"ok": false, "reason": gate}
	_receipts[receipt_id] = true
	_record("iap", "iap", "", 0, receipt_id)
	_apply_offer(offer, "iap", now)
	return {"ok": true, "reason": ""}

## Claim a rewarded-ad placement. Call ONLY from the ad SDK's
## rewarded callback, with the impression id as ref. day_key is the
## player's local date ("2026-12-13") so caps reset at their midnight.
## A dynamic placement (empty grant) passes the gate and records the
## claim; the game then pays its computed amount via earn().
func claim_reward(placement: Resource, day_key: String, now: int, ref: String = "") -> Dictionary:
	if ref != "" and _receipts.has(ref):
		return {"ok": false, "reason": "impression already granted"}
	if int(placement.daily_cap) <= 0:
		return {"ok": false, "reason": "placement disabled"}
	var claim: Dictionary = _claims.get(placement.id, {"day": "", "count": 0, "last": 0})
	if str(claim["day"]) != day_key:
		claim = {"day": day_key, "count": 0, "last": int(claim["last"])}
	if int(claim["count"]) >= int(placement.daily_cap):
		return {"ok": false, "reason": "daily cap reached"}
	if now - int(claim["last"]) < int(placement.cooldown_sec) and int(claim["last"]) > 0:
		return {"ok": false, "reason": "cooldown"}
	var grant: Dictionary = placement.grant
	if not grant.is_empty():
		var why := Grant.validate(grant, _currencies.keys())
		if why != "":
			return {"ok": false, "reason": why}
	claim["count"] = int(claim["count"]) + 1
	claim["last"] = now
	_claims[placement.id] = claim
	if ref != "":
		_receipts[ref] = true
	if not grant.is_empty():
		_apply_grant(grant, "ad", now)
	return {"ok": true, "reason": ""}

## Claims left today on a placement, for honest button labels
## ("+5 Gems, 2 left today" beats a button that silently dies).
func claims_left(placement: Resource, day_key: String) -> int:
	var claim: Dictionary = _claims.get(placement.id, {"day": "", "count": 0})
	if str(claim["day"]) != day_key:
		return int(placement.daily_cap)
	return maxi(0, int(placement.daily_cap) - int(claim["count"]))

func _offer_gate(offer: Resource) -> String:
	if offer == null or str(offer.id) == "":
		return "no offer"
	if bool(offer.one_time) and owned(str(offer.id)) > 0:
		return "already owned"
	for g in offer.grants:
		var why := Grant.validate(g, _currencies.keys())
		if why != "":
			return why
	return ""

func _apply_offer(offer: Resource, source: String, now: int) -> void:
	if bool(offer.one_time):
		_owned[offer.id] = owned(str(offer.id)) + 1
	for g in offer.grants:
		_apply_grant(g, source, now)
	purchased.emit(str(offer.id))

func _apply_grant(g: Dictionary, source: String, now: int) -> void:
	var id := str(g["id"])
	var amount := int(g.get("amount", 1))
	match str(g["kind"]):
		"currency":
			earn(id, amount, source)
		"item":
			_stock[id] = stock(id) + amount
		"cosmetic", "unlock", "slot":
			_owned[id] = owned(id) + amount
		"boost":
			var from := maxi(now, int(_boosts.get(id, 0)))
			_boosts[id] = from + int(g.get("duration_sec", 0)) * amount
	granted.emit(g.duplicate(), source)

func _record(kind: String, source: String, currency_id: String, delta: int, ref: String) -> void:
	_seq += 1
	_ledger.append({"seq": _seq, "kind": kind, "source": source,
		"currency": currency_id, "delta": delta,
		"balance_after": balance(currency_id) if currency_id != "" else 0,
		"ref": ref})

## For the save file. Receipts and claims ride along: losing them on
## restart would let a receipt or a capped ad grant twice.
func to_dict() -> Dictionary:
	return {"version": 1, "balances": _balances.duplicate(),
		"owned": _owned.duplicate(), "stock": _stock.duplicate(),
		"boosts": _boosts.duplicate(), "ledger": _ledger.duplicate(true),
		"receipts": _receipts.keys(), "claims": _claims.duplicate(true),
		"seq": _seq}

func from_dict(data: Dictionary) -> void:
	if int(data.get("version", 0)) != 1:
		return
	_balances = (data.get("balances", {}) as Dictionary).duplicate()
	_owned = (data.get("owned", {}) as Dictionary).duplicate()
	_stock = (data.get("stock", {}) as Dictionary).duplicate()
	_boosts = (data.get("boosts", {}) as Dictionary).duplicate()
	_ledger = (data.get("ledger", []) as Array).duplicate(true)
	_claims = (data.get("claims", {}) as Dictionary).duplicate(true)
	_seq = int(data.get("seq", _ledger.size()))
	_receipts.clear()
	for r in data.get("receipts", []):
		_receipts[str(r)] = true
	for id in _currencies:
		if not _balances.has(id):
			_balances[id] = 0

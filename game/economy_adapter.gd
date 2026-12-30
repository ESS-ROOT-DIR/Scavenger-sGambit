extends RefCounted
## Economy adapter (round179 alignment): the catalog
## economy files are synced byte-identical; this named
## adapter outside addons/economy owns the shipped
## tables and seams so the hub Gem Store keeps the
## shipped API and numbers exact. Meta still owns
## entitlements, balances, weekly reset, and manual
## selling; ad_rewards still owns the claim gate.
## Nothing here grants, charges, or pays: billing and
## ads are unwired, the placeholder refuses through
## the catalog wallet gate and grants nothing.
##
## Money law exact, no unit changes: bundle $9.99
## tentative (+2000 shards, +500 gems), starter pack
## $0.99 first week then $1.99, Remove Ads $4.99,
## gem store held in release while unwired, manual
## sell only with no auto-sell, shards bank instantly
## and clear on the weekly reset that rerolls
## friendships and nemesis while the rest
## accumulates, ads player-tapped with the exact
## reward stated first and a watched reward never
## cheated. Prices read from meta constants, never
## copied here.
##
## Catalog-only decisions, exact reasons:
## - claim_guard.gd brought: the synced wallet
##   preloads it, byte-identical wallet cannot parse
##   without it, and the wallet gate below exercises
##   its idempotency, cap, and rollback law.
## - economy_audit.gd omitted: shipped audit is
##   store_guard, ad_rewards, release_gate, and
##   catalog_errors() here; the audit defaults
##   contradict shipped law (shard ad trickle capped
##   at 5 against the shipped +10 extras, aggregate
##   ceilings against shared cap groups), so bringing
##   it is dead code or a numbers change.
## - placement_payout.gd omitted: Hero3D placement
##   match gem bands and coin purses; Scavenger has
##   no placement match and no coins, its gem faucet
##   is the exact ad and meta table. Bringing it
##   invents a faucet.
## - sell_policy.gd omitted: a 5 percent per stage
##   sell modifier to 2.20x contradicts the shipped
##   manual sell at exact gold value times quantity
##   with no auto-sell and no stage sweep.
## - shop_ui.gd omitted: the hub Gem Store and farm
##   shop are the shipped UI; shop_ui is a second
##   store bound to a wallet Scavenger does not use,
##   with a competitive coins mode that is not this
##   game. No dead store.
## - store_adapter.gd omitted: the Play Billing and
##   ad SDK seam for wallet grant_paid; no SDK caller
##   exists while billing and ads are unwired and
##   the placeholder grants nothing. The wiring
##   landing brings it, with the SDK. No dead store.
##
## Two shipped laws the catalog cannot express, kept
## in meta and ad_rewards and named by
## catalog_errors(): the bundle grants earnable
## shards for real money, and ad boosts live on the
## farm and hub where catalog boost placements may
## not. Validation reports exactly those seven
## divergences; the adapter never edits shipped
## numbers to please the catalog.

const Meta := preload("res://game/meta.gd")
const AdRewards := preload("res://game/ad_rewards.gd")
const Catalog := preload(
	"res://addons/economy/catalog.gd")
const CurrencyRes := preload(
	"res://addons/economy/currency.gd")
const OfferRes := preload(
	"res://addons/economy/offer.gd")
const PlacementRes := preload(
	"res://addons/economy/reward_placement.gd")
const Wallet := preload(
	"res://addons/economy/wallet.gd")

const PRODUCTS := ["starter_pack", "remove_ads",
	"bundle"]


## Shipped price in cents, -1 for an unknown product.
## Starter first-seen is the caller's meta fact; the
## first-week rule is meta's, read from its constants.
static func price_cents(product_id: String,
		now: int = -1,
		starter_first_seen_unix: int = 0) -> int:
	match product_id:
		"bundle":
			return Meta.BUNDLE_CENTS
		"remove_ads":
			return Meta.REMOVE_ADS_CENTS
		"starter_pack":
			var at := now if now >= 0 else int(
				Time.get_unix_time_from_system())
			if starter_first_seen_unix <= 0 \
					or at - starter_first_seen_unix \
						< Meta.STARTER_WEEK_SEC:
				return Meta.STARTER_FIRST_WEEK_CENTS
			return Meta.STARTER_LATER_CENTS
	return -1


## Honest placeholder until Google Play billing is
## wired: a tap grants nothing and says so, exact
## shipped words. Known products refuse through the
## catalog wallet real-money gate first, so a future
## wiring cannot quietly turn this into a grant.
static func purchase_placeholder(
		product_id: String) -> Dictionary:
	if product_id in PRODUCTS:
		var wallet: RefCounted = Wallet.new()
		wallet.setup(currency_resources())
		for offer in offer_resources():
			if str(offer.id) == product_id:
				var verdict: Dictionary = \
					wallet.purchase(offer)
				if bool(verdict["ok"]):
					# Unreachable while offers carry
					# an iap_sku; refuse anyway, a
					# placeholder never grants.
					break
	return {"ok": false, "product": product_id,
		"reason": "Google Play billing is not wired "
			+ "yet. Nothing was charged, "
			+ "nothing granted."}


## Shipped currencies as catalog data. Gems are the
## only purchasable currency; shards are earned and
## never sold; no balance cap eats a purchase.
static func currency_resources() -> Array:
	var out: Array = []
	for row in [["gold", "Gold", false],
			["gems", "Gems", true],
			["shards", "Soul Shards", false]]:
		var c: Resource = CurrencyRes.new()
		c.id = row[0]
		c.title = row[1]
		c.earnable = true
		c.purchasable = row[2]
		c.max_balance = 0
		out.append(c)
	return out


## Shipped cash offers as catalog data: one-time,
## real-money sku per product, no currency price.
## Grants carry the money and unlock facts; bundle
## entitlements catalog kinds cannot express
## (nemesis threshold, weekly friend, Endless tier)
## stay meta law, applied only by its verified
## purchase callback.
static func offer_resources() -> Array:
	var rows := {
		"starter_pack": [{"kind": "unlock",
			"id": "starter_pack_extras",
			"amount": 1}],
		"remove_ads": [{"kind": "unlock",
			"id": "remove_ads", "amount": 1}],
		"bundle": [
			{"kind": "currency", "id": "shards",
				"amount": Meta.BUNDLE_SHARDS},
			{"kind": "currency", "id": "gems",
				"amount": Meta.BUNDLE_GEMS},
			{"kind": "unlock",
				"id": "class_starfall",
				"amount": 1}],
	}
	var out: Array = []
	for product_id in PRODUCTS:
		var o: Resource = OfferRes.new()
		o.id = product_id
		o.title = product_id
		o.category = "supporter"
		o.price_currency = ""
		o.price_amount = 0
		o.iap_sku = product_id
		o.one_time = true
		o.competitive_safe = false
		var grants: Array[Dictionary] = []
		for g in rows[product_id]:
			grants.append(g)
		o.grants = grants
		out.append(o)
	return out


## Shipped ad placements as catalog data, read from
## the ad_rewards table so amounts, caps, cooldowns,
## and contexts cannot drift. reward_label is the
## exact shipped button deal, stated before the tap.
static func placement_resources() -> Array:
	var out: Array = []
	var day := Time.get_date_string_from_system()
	for placement_id in AdRewards.PLACEMENTS:
		var row: Dictionary = \
			AdRewards.PLACEMENTS[placement_id]
		var p: Resource = PlacementRes.new()
		p.id = placement_id
		p.context = str(row["context"])
		p.daily_cap = int(row["daily_cap"])
		p.cooldown_sec = int(row["cooldown_sec"])
		p.reward_label = AdRewards.button_label(
			AdRewards.new_state(), placement_id, day)
		var currency_id := str(row["currency"])
		if currency_id in ["gold", "gems"]:
			p.grant = {"kind": "currency",
				"id": currency_id,
				"amount": int(row["amount"])}
		else:
			# Boost seconds are the shipped amount;
			# the meal row amount is its multiplier,
			# its clock is the 60 minute meal.
			var duration := int(row["amount"]) \
				if currency_id != "meal_boost" \
				else 3600
			p.grant = {"kind": "boost",
				"id": currency_id, "amount": 1,
				"duration_sec": duration}
		out.append(p)
	return out


## Catalog validation over the shipped tables. The
## seven known divergences in the header are the
## whole list; anything else here is real drift.
static func catalog_errors() -> Array:
	return Catalog.validate(currency_resources(),
		offer_resources(), placement_resources())

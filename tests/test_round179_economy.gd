extends SceneTree
## Round179 economy alignment: catalog shared files
## synced byte-identical (catalog, reward_placement,
## wallet, plus claim_guard which wallet preloads),
## shipped money law exact through
## game/economy_adapter.gd. Red first: settled law
## green on the old tree, catalog guards and the
## adapter red until the sync lands. Catalog-only
## economy_audit, placement_payout, sell_policy,
## shop_ui, store_adapter stay omitted: no shipped
## surface uses them (see adapter header).
## Run: godot --headless -s \
##   tests/test_round179_economy.gd

const Meta := preload("res://game/meta.gd")
const AdRewards := preload("res://game/ad_rewards.gd")
const StoreGuard := preload("res://game/store_guard.gd")
const Reset := preload("res://game/weekly_season_reset.gd")
const ReleaseGate := preload(
	"res://addons/release_gate/release_gate.gd")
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
var Adapter: Variant = load(
	"res://game/economy_adapter.gd") \
	if ResourceLoader.exists(
		"res://game/economy_adapter.gd") else null

var failures := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func currency(id: String, purchasable: bool,
		cap: int = 0) -> Resource:
	var c: Resource = CurrencyRes.new()
	c.id = id
	c.title = id.capitalize()
	c.purchasable = purchasable
	c.max_balance = cap
	return c

func offer(id: String, sku: String,
		grants: Array) -> Resource:
	var o: Resource = OfferRes.new()
	o.id = id
	o.title = id
	o.price_currency = ""
	o.price_amount = 0
	o.iap_sku = sku
	o.one_time = true
	var typed: Array[Dictionary] = []
	for g in grants:
		typed.append(g)
	o.grants = typed
	return o

func placement(id: String, context: String) -> Resource:
	var p: Resource = PlacementRes.new()
	p.id = id
	p.context = context
	p.grant = {"kind": "currency", "id": "gems",
		"amount": 20}
	p.daily_cap = 3
	p.cooldown_sec = 3600
	return p

func wallet() -> RefCounted:
	var w: RefCounted = Wallet.new()
	w.setup([currency("gold", false),
		currency("gems", true),
		currency("shards", false)])
	return w

func _init() -> void:
	# --- Settled money law, green before and after. ---
	var m: RefCounted = Meta.new()
	m.starter_first_seen_unix = 1000000
	check("prices exact bundle starter remove-ads",
		Meta.BUNDLE_CENTS == 999
		and Meta.BUNDLE_SHARDS == 2000
		and Meta.BUNDLE_GEMS == 500
		and m.starter_pack_price_cents(1000000) == 99
		and m.starter_pack_price_cents(
			1000000 + Meta.STARTER_WEEK_SEC) == 199
		and Meta.REMOVE_ADS_CENTS == 499
		and "$9.99" in m.bundle_label()
		and "$0.99" in m.starter_pack_label(1000000)
		and "$4.99" in m.remove_ads_label())
	var ph: Dictionary = m.purchase_placeholder("bundle")
	check("billing unwired placeholder grants nothing",
		not bool(ph["ok"]) and not m.bundle_owned
		and m.shards == 0 and m.gems == 0
		and "not wired" in str(ph["reason"]), ph)
	check("gem store hold release hides unwired cash ads",
		not ReleaseGate.BILLING_WIRED
		and not ReleaseGate.ADS_WIRED
		and not ReleaseGate.cash_store_visible(true)
		and not ReleaseGate.ad_rewards_visible(true)
		and ReleaseGate.cash_store_visible(false))
	var prot := StoreGuard.protected_ids()
	var ceiling_ok := true
	for v in StoreGuard.SKUS.values():
		if int(v[1]) > StoreGuard.PRICE_CEILING_CENTS:
			ceiling_ok = false
	check("store guard gems only shards never sold",
		StoreGuard.grant_ok(
			{"kind": "currency", "id": "gems"}, prot)
		and not StoreGuard.grant_ok(
			{"kind": "currency", "id": "shards"}, prot)
		and not StoreGuard.grant_ok(
			{"kind": "boost", "id": "farm_speed"}, prot)
		and ceiling_ok)
	# Manual sell only: banking pays no gold, the shop
	# sell pays the exact total, oversell moves nothing.
	var banked: int = m.bank_materials(
		{"wood": 10, "mithril": 2})
	var gold_before: int = m.gold
	var paid: int = m.sell_material("wood", 4)
	check("manual sell exact no auto-sell",
		banked == 12 and gold_before == 0 and paid == 4
		and m.gold == 4
		and int(m.material_bank.get("wood", 0)) == 6
		and m.sell_material("wood", 99) == 0
		and m.gold == 4,
		[banked, paid, m.gold, m.material_bank])
	# Shards bank instantly on earn, no unbanked pile.
	m.earn(37)
	check("shards instant on earn",
		m.shards == 37 and m.unbanked_shards == 0,
		[m.shards, m.unbanked_shards])
	# Weekly reset: shards clear, friendships and
	# nemesis reroll, everything else accumulates.
	var before := {"world_seed": 12345, "shards": 999,
		"unbanked_shards": 50, "gold": 500, "gems": 7,
		"unlocks": ["class_climber"],
		"rival_state": {"Vex": {
			"disposition": "nemesis",
			"friendship": 900}},
		"drafted_relics": ["blood_pact"]}
	var due: Dictionary = Reset.apply(
		before, "season_12", "season_13")
	var fresh: Dictionary = due["meta"]
	var friendships_zero := true
	for id in fresh["rival_state"]:
		if int(fresh["rival_state"][id]
				.get("friendship", -1)) != 0:
			friendships_zero = false
	check("weekly reset shards clear rest accumulates",
		bool(due["due"]) and int(fresh["shards"]) == 0
		and int(fresh["unbanked_shards"]) == 0
		and friendships_zero
		and int(fresh["gold"]) == 500
		and int(fresh["gems"]) == 7
		and fresh["unlocks"] == ["class_climber"],
		fresh)
	# Ads: player-tapped, exact reward stated first,
	# only the sdk rewarded callback pays, never cheat
	# a watched reward, caps and rollback enforced.
	var label := AdRewards.button_label(
		AdRewards.new_state(), "farm_gold", "2026-12-18")
	var s := AdRewards.new_state()
	var t := 2000000
	var first: Dictionary = AdRewards.claim(
		s, "farm_gold", "farm", "sdk:r179a",
		t, "2026-12-18")
	check("ad exact label sdk claim pays exact",
		label == "▶ Ad: +50 🪙 gold\n5 left today"
		and bool(first["ok"])
		and int(first["amount"]) == 50
		and str(first["currency"]) == "gold"
		and int(first["shards"]) == 0
		and int(first["premium_gems"]) == 0,
		[label, first])
	check("ad dev bare duplicate wrong-context refused",
		not AdRewards.claim(s, "farm_gold", "farm",
			"dev:x", t + 3700, "2026-12-18")["ok"]
		and not AdRewards.claim(s, "farm_gold", "farm",
			"bare", t + 3700, "2026-12-18")["ok"]
		and not AdRewards.claim(s, "farm_gold", "farm",
			"sdk:r179a", t + 3700, "2026-12-18")["ok"]
		and not AdRewards.claim(s, "farm_gold", "hub",
			"sdk:r179b", t + 3700, "2026-12-18")["ok"]
		and not AdRewards.claim(s, "farm_gold", "farm",
			"sdk:r179c", t - 10, "2026-12-18")["ok"])
	check("ad contexts calm only placements exact",
		AdRewards.ALLOWED_CONTEXTS
			== ["farm", "results", "hub"]
		and AdRewards.PLACEMENTS.size() == 12
		and int(AdRewards.PLACEMENTS["farm_gold"]
			["amount"]) == 50
		and int(AdRewards.PLACEMENTS["farm_gems"]
			["daily_cap"]) == 3
		and AdRewards.EXTRA_PREMIUM_GEMS == 5
		and AdRewards.EXTRA_SHARDS == 10)

	# --- Catalog guards, red until the sync lands. ---
	var currencies := [currency("gold", false),
		currency("gems", true),
		currency("shards", false)]
	var calm: Array = Catalog.validate(
		currencies, [], [placement("ok_farm", "farm"),
			placement("ok_hub", "hub"),
			placement("ok_results", "results")])
	check("catalog calm contexts validate clean",
		calm.is_empty(), calm)
	for bad in ["death", "solo_death", "live_match",
			"match", "combat", "gameplay", "nowhere"]:
		var errs: Array = Catalog.validate(
			currencies, [], [placement("bad", bad)])
		check("catalog rejects context " + bad,
			errs.size() == 1, errs)
	var probe: Resource = PlacementRes.new()
	check("placement reward_label exact-reward field",
		probe.get("reward_label") == "",
		probe.get("reward_label"))
	check("claim_guard brought wallet dependency",
		ResourceLoader.exists(
			"res://addons/economy/claim_guard.gd"))
	# Wallet purchase gate: whole-offer validation
	# before spending, refusal leaves wallet whole.
	var w := wallet()
	w.earn("gold", 100, "test")
	var empty_offer := offer("empty", "", [])
	var negative := offer("negative", "",
		[{"kind": "currency", "id": "gems",
			"amount": 5}])
	negative.price_currency = "gold"
	negative.price_amount = -5
	var both := offer("both", "sku_both",
		[{"kind": "currency", "id": "gems",
			"amount": 5}])
	both.price_currency = "gold"
	both.price_amount = 10
	check("wallet refuses empty negative both-ways",
		not w.purchase(empty_offer)["ok"]
		and not w.purchase(negative)["ok"]
		and not w.grant_paid(both, "rcpt-both")["ok"]
		and w.balance("gold") == 100
		and w.balance("gems") == 0)
	var capped := Wallet.new()
	capped.setup([currency("gold", false),
		currency("gems", true, 10)])
	capped.earn("gold", 100, "test")
	capped.earn("gems", 8, "test")
	var clip := offer("clip", "",
		[{"kind": "currency", "id": "gems",
			"amount": 5}])
	clip.price_currency = "gold"
	clip.price_amount = 10
	var clip_r: Dictionary = capped.purchase(clip)
	check("wallet cap-clip refusal keeps full price",
		not bool(clip_r["ok"])
		and capped.balance("gold") == 100
		and capped.balance("gems") == 8, clip_r)
	# grant_paid: real-money offers only, once per
	# receipt, receipts and impressions separate.
	var w2 := wallet()
	var free_offer := offer("free", "",
		[{"kind": "currency", "id": "gems",
			"amount": 5}])
	var paid_offer := offer("paid", "sku_paid",
		[{"kind": "currency", "id": "gems",
			"amount": 5}])
	check("grant_paid refuses non-iap grants iap once",
		not w2.grant_paid(free_offer, "rcpt-1")["ok"]
		and w2.balance("gems") == 0
		and bool(w2.grant_paid(
			paid_offer, "rcpt-1")["ok"])
		and w2.balance("gems") == 5
		and not w2.grant_paid(
			paid_offer, "rcpt-1")["ok"]
		and w2.balance("gems") == 5)
	# Claim gate: impression id required, duplicate
	# and clock rollback refuse, watched reward pays.
	var w3 := wallet()
	var p := placement("farm_gems", "farm")
	check("claim no impression id does not pay",
		not w3.claim_reward(
			p, "2026-12-18", t, "")["ok"]
		and w3.balance("gems") == 0)
	check("claim pays once duplicate refused",
		bool(w3.claim_reward(
			p, "2026-12-18", t, "imp-1")["ok"])
		and w3.balance("gems") == 20
		and not w3.claim_reward(
			p, "2026-12-18", t + 3700, "imp-1")["ok"]
		and w3.balance("gems") == 20
		and w3.claims_left(p, "2026-12-18") == 2)
	check("claim clock rollback refused",
		not w3.claim_reward(p, "2026-12-17",
			t - 90000, "imp-2")["ok"]
		and w3.balance("gems") == 20)
	check("receipt impression namespaces separate",
		bool(w3.grant_paid(paid_offer, "imp-1")["ok"])
		and w3.balance("gems") == 25)
	var w4 := wallet()
	w4.from_dict({"version": 1, "balances": {},
		"receipts": ["legacy-1"], "claims": {}})
	# Catalog quirk, pinned exact: legacy receipts
	# migrate into both _receipts namespaces and
	# grant_paid honors them, but the claim gate
	# consults ClaimGuard only, so a legacy
	# impression id is not honored there. No legacy
	# wallet save exists in Scavenger (the module
	# was dormant, shipped ads gate in ad_rewards);
	# a catalog fix belongs upstream, never a
	# diverged edit here.
	check("legacy receipt honored claim quirk exact",
		not w4.grant_paid(
			paid_offer, "legacy-1")["ok"]
		and bool(w4.claim_reward(
			p, "2026-12-18", t, "legacy-1")["ok"])
		and w4.balance("gems") == 20)
	# Catalog-only dead surfaces stay omitted.
	var omitted_ok := true
	for f in ["economy_audit", "placement_payout",
			"sell_policy", "shop_ui", "store_adapter"]:
		if ResourceLoader.exists(
				"res://addons/economy/" + f + ".gd"):
			omitted_ok = false
	check("catalog-only dead store audit omitted",
		omitted_ok)

	# --- Adapter, red until it lands. ---
	check("economy adapter exists", Adapter != null)
	if Adapter != null:
		# Starter price needs first-seen; adapter
		# takes it explicitly, meta owns the clock.
		check("adapter starter price first week later",
			Adapter.price_cents("starter_pack", t, t)
				== 99
			and Adapter.price_cents("starter_pack",
				t + Meta.STARTER_WEEK_SEC, t) == 199
			and Adapter.price_cents("remove_ads", t)
				== 499
			and Adapter.price_cents("bundle", t) == 999
			and Adapter.price_cents("nope", t) == -1)
		var aph: Dictionary = \
			Adapter.purchase_placeholder("bundle")
		check("adapter placeholder unwired grants zero",
			not bool(aph["ok"])
			and str(aph["product"]) == "bundle"
			and "not wired" in str(aph["reason"])
			and not Adapter.purchase_placeholder(
				"starter_pack")["ok"]
			and not Adapter.purchase_placeholder(
				"nope")["ok"], aph)
		var offers: Array = Adapter.offer_resources()
		var offer_ids: Array = []
		for o in offers:
			offer_ids.append(str(o.id))
		var offers_ok: bool = offer_ids == [
			"starter_pack", "remove_ads", "bundle"]
		for o in offers:
			if not bool(o.one_time) \
					or str(o.iap_sku) == "" \
					or int(o.price_amount) != 0:
				offers_ok = false
		check("adapter offers shipped three one-time",
			offers_ok, offer_ids)
		var places: Array = \
			Adapter.placement_resources()
		var labels_ok := places.size() == 12
		for p2 in places:
			if str(p2.get("reward_label")) == "" \
					or str(p2.context) not in \
						["farm", "results", "hub"]:
				labels_ok = false
		check("adapter placements exact reward labels",
			labels_ok, places.size())
		# Catalog cannot express two shipped laws:
		# bundle grants earnable shards for real
		# money, ad boosts live on farm and hub.
		# Adapter keeps shipped law in meta and
		# ad_rewards; validation names exactly
		# those divergences and nothing else.
		var errs2: Array = Adapter.catalog_errors()
		var shard_errs := 0
		var boost_errs := 0
		for e in errs2:
			if "shards" in str(e):
				shard_errs += 1
			if "boost" in str(e):
				boost_errs += 1
		check("adapter catalog divergences exact seven",
			errs2.size() == 7 and shard_errs == 1
			and boost_errs == 6, errs2)
		var hub_consts: Dictionary = load(
			"res://game/hub.gd").get_script_constant_map()
		check("hub gem store wired through adapter",
			hub_consts.get("EconomyAdapter") == Adapter)

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

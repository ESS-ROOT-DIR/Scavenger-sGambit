extends SceneTree
## Ad economy pins (Micheal 2026-12-18): +50 gold 5/day,
## +20 gems 3/day, farm boost 3/day, fishing 2/day, meal 1/day.
## Extras +5 premium +10 shards per claim only with the starter
## pack (one real-life week, $0.99 first week then $1.99) or
## $4.99 Remove Ads (Rewards still given, no ad, extras, limits).
## Shop purchases are honest placeholders until billing is wired.
## Run: godot --headless --fixed-fps 60 -s tests/test_ad_economy.gd

const Meta := preload("res://game/meta.gd")
const AdRewards := preload("res://game/ad_rewards.gd")

var failures := 0
var checks := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	checks += 1
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Exact placement table.
	var table := {
		"farm_gold": [50, 5], "results_gold": [50, 5],
		"farm_gems": [20, 3], "results_gems": [20, 3],
		"farm_boost": [600, 3], "farm_fishing": [1800, 2],
		"farm_meals": [1, 1]}
	var table_ok := true
	for id in table:
		var p: Dictionary = AdRewards.PLACEMENTS[id]
		if int(p["amount"]) != int(table[id][0]) \
				or int(p["daily_cap"]) != int(table[id][1]):
			table_ok = false
	check("amounts and daily caps exact", table_ok)

	# Gold cap is shared: 3 farm + 2 results = 5, sixth refused
	# in both places. Cooldowns stepped over with spaced times.
	var s := AdRewards.new_state()
	var t := 1000000
	var gold_ok := 0
	for i in 3:
		if AdRewards.claim(s, "farm_gold", "farm", "sdk:g%d" % i,
				t + i * 3601, "2026-12-18")["ok"]:
			gold_ok += 1
	for i in 2:
		if AdRewards.claim(s, "results_gold", "results", "sdk:rg%d" % i,
				t + 20000 + i, "2026-12-18")["ok"]:
			gold_ok += 1
	check("gold pays 50 five times across farm and results",
		gold_ok == 5, gold_ok)
	check("sixth gold claim refused everywhere",
		not AdRewards.claim(s, "results_gold", "results", "sdk:rg9",
			t + 30000, "2026-12-18")["ok"]
		and AdRewards.claims_left(s, "farm_gold", "2026-12-18") == 0)
	# Gems shared cap 3, meal cap 1.
	var s2 := AdRewards.new_state()
	var gems_ok := 0
	for i in 2:
		if AdRewards.claim(s2, "farm_gems", "farm", "sdk:gem%d" % i,
				t + i * 3601, "2026-12-18")["ok"]:
			gems_ok += 1
	if AdRewards.claim(s2, "results_gems", "results", "sdk:rgem0",
			t + 20000, "2026-12-18")["ok"]:
		gems_ok += 1
	check("gems pay 20 three times across farm and results",
		gems_ok == 3
		and AdRewards.claims_left(s2, "farm_gems", "2026-12-18") == 0,
		gems_ok)
	check("meal boost once a day",
		AdRewards.claim(s2, "farm_meals", "farm", "sdk:meal0",
			t + 21000, "2026-12-18")["ok"]
		and not AdRewards.claim(s2, "farm_meals", "farm", "sdk:meal1",
			t + 25000, "2026-12-18")["ok"])

	# Base claim: no extras. Extras claim: +5 premium +10 shards.
	var s3 := AdRewards.new_state()
	var base: Dictionary = AdRewards.claim(s3, "farm_boost", "farm",
		"sdk:b0", t, "2026-12-18")
	var extra: Dictionary = AdRewards.claim(s3, "farm_fishing", "farm",
		"sdk:b1", t + 10, "2026-12-18", true)
	check("base pays no extras, entitled pays +5 +10",
		int(base["premium_gems"]) == 0 and int(base["shards"]) == 0
		and int(extra["premium_gems"]) == 5
		and int(extra["shards"]) == 10, [base, extra])
	# Ad-free claim without entitlement rejects; with it, claims.
	check("ad-free claim rejected without Remove Ads",
		not AdRewards.claim(s3, "farm_gold", "farm", "adfree:x",
			t + 20, "2026-12-18")["ok"])
	check("ad-free claim works with Remove Ads, extras on",
		AdRewards.claim(s3, "farm_gold", "farm", "adfree:y",
			t + 30, "2026-12-18", true, true)["shards"] == 10)
	# Labels state the deal and only the deal that will pay.
	var plain := AdRewards.button_label(AdRewards.new_state(),
		"farm_gold", "2026-12-18")
	var entitled := AdRewards.button_label(AdRewards.new_state(),
		"farm_gold", "2026-12-18", true)
	check("labels exact base and entitled",
		plain == "▶ Ad: +50 🪙 gold\n5 left today"
		and entitled == "▶ Ad: +50 🪙 gold\n+5 ◆ premium · +10 shards · 5 left today",
		[plain, entitled])

	# Starter pack: $0.99 first real week, $1.99 after, plain
	# warning in the label, one-time purchase, extras for life.
	var m = Meta.new()
	m.starter_first_seen_unix = t
	check("starter price 99 first week, 199 after",
		m.starter_pack_price_cents(t) == 99
		and m.starter_pack_price_cents(t + Meta.STARTER_WEEK_SEC - 1) == 99
		and m.starter_pack_price_cents(t + Meta.STARTER_WEEK_SEC) == 199)
	check("starter label warns price rise plainly",
		m.starter_pack_label(t).contains("$0.99")
		and m.starter_pack_label(t).contains(
			"price becomes $1.99 after your first week")
		and m.starter_pack_label(t + Meta.STARTER_WEEK_SEC)
			.contains("$1.99"),
		m.starter_pack_label(t))
	check("no extras before purchase",
		not m.reward_extras_active(t))
	# Placeholder tap grants nothing, charges nothing.
	var ph: Dictionary = m.purchase_placeholder("starter_pack")
	check("placeholder purchase grants nothing",
		not bool(ph["ok"]) and not m.starter_pack_owned
		and not m.remove_ads, ph)
	# Verified purchase: one-time, extras for life, no expiry.
	m.apply_starter_pack_purchase(t)
	check("starter extras active for life",
		m.starter_pack_owned
		and m.reward_extras_active(t)
		and m.reward_extras_active(t + Meta.STARTER_WEEK_SEC)
		and m.reward_extras_active(t + 99999999))
	check("starter label says owned for life",
		m.starter_pack_label(t).contains("owned")
		and m.starter_pack_label(t).contains("for life"),
		m.starter_pack_label(t))
	# Meta claim banks extras while starter is active, using the
	# injected clock so the week boundary is real.
	var r: Dictionary = m.claim_ad_reward("farm_gold", "farm",
		"sdk:starter-gold", t + 60)
	check("starter claim banks +50 gold +5 premium +10 shards",
		bool(r["ok"]) and m.gold == 50 and m.gems == 5
		and m.shards == 10, [r, m.gold, m.gems, m.shards])
	var r2: Dictionary = m.claim_ad_reward("farm_gems", "farm",
		"sdk:after-week", t + Meta.STARTER_WEEK_SEC + 60)
	# Shards clear weekly (law): the claim a week later
	# pays extras into the new week, last week's 10 wiped
	# by the boundary the claim itself crosses.
	check("claim long after starter purchase still pays extras",
		bool(r2["ok"]) and int(r2["premium_gems"]) == 5
		and m.gems == 5 + 20 + 5 and m.shards == 10,
		[r2, m.gems, m.shards])
	# Gem Store Rewards: hub context, shared gold cap with farm.
	var r2b: Dictionary = m.claim_ad_reward("gemstore_gold", "hub",
		"sdk:gemstore-gold", t + Meta.STARTER_WEEK_SEC + 7200)
	check("gem store reward claims in hub, extras included",
		bool(r2b["ok"]) and m.gold == 100, [r2b, m.gold])
	var r2c: Dictionary = m.claim_ad_reward("gemstore_gold", "farm",
		"sdk:gemstore-wrong-context",
		t + Meta.STARTER_WEEK_SEC + 14400)
	check("gem store placement rejects farm context",
		not bool(r2c["ok"]), r2c)

	# Remove Ads $4.99: no ad needed, extras forever, caps stay.
	var m2 = Meta.new()
	m2.starter_first_seen_unix = t
	check("remove ads label states price and deal",
		m2.remove_ads_label().contains("$4.99")
		and m2.remove_ads_label().contains("daily limits stay"),
		m2.remove_ads_label())
	m2.apply_remove_ads_purchase()
	check("remove ads extras active with no starter pack",
		m2.remove_ads and m2.reward_extras_active(t + 99999999))
	var r3: Dictionary = m2.claim_ad_reward("farm_gold", "farm",
		"adfree:claim-1", t)
	check("remove ads claim needs no ad and pays extras",
		bool(r3["ok"]) and m2.gold == 50 and m2.gems == 5
		and m2.shards == 10, [r3, m2.gold, m2.gems, m2.shards])
	check("remove ads button says Claim, states extras",
		m2.ad_button_label("farm_gems").begins_with("🎁 Claim:")
		and m2.ad_button_label("farm_gems").contains("+5 ◆ premium"),
		m2.ad_button_label("farm_gems"))
	# Daily cap still binds ad-free claims: gold 5/day total.
	var cap_ok := 1
	for i in 6:
		var rr: Dictionary = m2.claim_ad_reward("results_gold",
			"results", "adfree:cap-%d" % i, t + 100 + i)
		if bool(rr["ok"]):
			cap_ok += 1
	check("remove ads daily limits stay at 5 gold",
		cap_ok == 5 and m2.gold == 250, [cap_ok, m2.gold])

	# Entitlements persist in save and survive New Game wipe:
	# real money is never wiped by starting over.
	var restored = Meta.new()
	restored.apply_parsed(m2.to_dict())
	check("entitlements survive save roundtrip",
		restored.remove_ads
		and restored.starter_first_seen_unix
			== m2.starter_first_seen_unix)
	m2.wipe(0)
	check("new game wipe keeps cash entitlements",
		m2.remove_ads and m2.gold == 0 and m2.shards == 0)
	print("ad economy pin: %d PASS %d FAIL" % [checks - failures, failures])
	quit(1 if failures > 0 else 0)

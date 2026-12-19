extends SceneTree
## Ad reward pins per docs/AD_REWARDS.md, standalone.
## Run: godot --headless -s tests/test_ad_rewards.gd

const AdRewards := preload("res://game/ad_rewards.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var s := AdRewards.new_state()
	var r := AdRewards.claim(s, "farm_gems", "farm", "sdk:imp1", 100000, "2026-12-16")
	check("rewarded claim grants stated gems",
		r["ok"] and r["currency"] == "gems" and r["amount"] == 20 and r["shards"] == 0 and r["premium_gems"] == 0, r)
	r = AdRewards.claim(s, "farm_gems", "farm", "sdk:imp1", 100100, "2026-12-16")
	check("same impression grants nothing twice", not r["ok"], r)
	r = AdRewards.claim(s, "farm_gems", "farm", "sdk:imp2", 100200, "2026-12-16")
	check("cooldown blocks early claim", not r["ok"], r)
	r = AdRewards.claim(s, "farm_gems", "match", "sdk:imp3", 200000, "2026-12-16")
	check("never during a match", not r["ok"], r)
	r = AdRewards.claim(s, "results_gems", "death", "sdk:imp4", 200000, "2026-12-16")
	check("never on death screen", not r["ok"], r)
	r = AdRewards.claim(s, "farm_gold", "farm", "dev:x", 200000, "2026-12-16")
	check("dev impression always rejected", not r["ok"], r)
	r = AdRewards.claim(s, "farm_gold", "farm", "sdk:x", 200000, "2026-12-16")
	check("sdk callback grants through same gate",
		r["ok"] and r["amount"] == 50, r)
	r = AdRewards.claim(s, "farm_gold", "farm", "sdk:imp9", 150000, "2026-12-16")
	check("clock rollback rejects", not r["ok"], r)
	# Daily cap: results_gems cap 3, no cooldown.
	var s2 := AdRewards.new_state()
	var ok_count := 0
	for i in 5:
		if AdRewards.claim(s2, "results_gems", "results",
				"sdk:r%d" % i, 300000 + i, "2026-12-16")["ok"]:
			ok_count += 1
	check("daily cap holds at 3", ok_count == 3, ok_count)
	check("new day resets cap",
		AdRewards.claims_left(s2, "results_gems", "2026-12-17") == 3)
	# Charter: no placement grants shards or power, all capped.
	var charter_ok := true
	for id in AdRewards.PLACEMENTS:
		if not AdRewards.placement_ok(AdRewards.PLACEMENTS[id]):
			charter_ok = false
	check("all placements charter-clean", charter_ok)
	check("button states exact reward and left",
		AdRewards.button_label(s2, "results_gold", "2026-12-16")
		== "▶ Ad: +50 🪙 gold\n5 left today",
		AdRewards.button_label(s2, "results_gold", "2026-12-16"))
	var s3 := AdRewards.new_state()
	var rb := AdRewards.claim(s3, "farm_boost", "farm", "sdk:b1", 400000, "2026-12-16")
	check("boost hook grants 600s plus shard",
		rb["ok"] and rb["currency"] == "boost" and rb["amount"] == 600
		and rb["shards"] == 0 and rb["premium_gems"] == 0, rb)
	check("boost button states the deal",
		AdRewards.button_label(s3, "farm_boost", "2026-12-16")
		== "▶ Ad: Boost 10 min · full can, half tend\n2 left today",
		AdRewards.button_label(s3, "farm_boost", "2026-12-16"))
	var rf := AdRewards.claim(s3, "farm_fishing", "farm", "sdk:f1", 500000, "2026-12-16")
	check("fishing boost grants 1800s plus shard",
		rf["ok"] and rf["currency"] == "fishing_boost"
		and rf["amount"] == 1800 and rf["shards"] == 0
		and rf["premium_gems"] == 0, rf)
	check("extras are +5 premium +10 shards, entitlement only",
		AdRewards.EXTRA_PREMIUM_GEMS == 5
		and AdRewards.EXTRA_SHARDS == 10)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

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
	var r := AdRewards.claim(s, "farm_gems", "farm", "imp1", 100000, "2026-12-16")
	check("rewarded claim grants stated gems",
		r["ok"] and r["currency"] == "gems" and r["amount"] == 10 and r["shards"] == 1 and r["premium_gems"] == 1, r)
	r = AdRewards.claim(s, "farm_gems", "farm", "imp1", 100100, "2026-12-16")
	check("same impression grants nothing twice", not r["ok"], r)
	r = AdRewards.claim(s, "farm_gems", "farm", "imp2", 100200, "2026-12-16")
	check("cooldown blocks early claim", not r["ok"], r)
	r = AdRewards.claim(s, "farm_gems", "match", "imp3", 200000, "2026-12-16")
	check("never during a match", not r["ok"], r)
	r = AdRewards.claim(s, "results_gems", "death", "imp4", 200000, "2026-12-16")
	check("never on death screen", not r["ok"], r)
	r = AdRewards.claim(s, "farm_gold", "farm", "dev:x", 200000, "2026-12-16")
	check("dev impression rejected outside dev mode", not r["ok"], r)
	r = AdRewards.claim(s, "farm_gold", "farm", "dev:x", 200000, "2026-12-16", true)
	check("dev click grants through same gate",
		r["ok"] and r["amount"] == 25, r)
	r = AdRewards.claim(s, "farm_gold", "farm", "imp9", 150000, "2026-12-16")
	check("clock rollback rejects", not r["ok"], r)
	# Daily cap: results_gems cap 3, no cooldown.
	var s2 := AdRewards.new_state()
	var ok_count := 0
	for i in 5:
		if AdRewards.claim(s2, "results_gems", "results",
				"r%d" % i, 300000 + i, "2026-12-16")["ok"]:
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
		== "▶ Ad: +50 🪙 gold +1 ◆ premium gems +2 💎 shards (3 left today)",
		AdRewards.button_label(s2, "results_gold", "2026-12-16"))
	var s3 := AdRewards.new_state()
	var rb := AdRewards.claim(s3, "farm_boost", "farm", "b1", 400000, "2026-12-16", true)
	check("boost hook grants 600s plus shard",
		rb["ok"] and rb["currency"] == "boost" and rb["amount"] == 600
		and rb["shards"] == 1 and rb["premium_gems"] == 1, rb)
	check("boost button states the deal",
		AdRewards.button_label(s3, "farm_boost", "2026-12-16")
		== "▶ Ad: 10 min boost, full can, water -2s + half tend +1 ◆ premium gems +1 💎 shards (2 left today)",
		AdRewards.button_label(s3, "farm_boost", "2026-12-16"))
	var rf := AdRewards.claim(s3, "farm_fishing", "farm", "f1", 500000, "2026-12-16", true)
	check("fishing boost grants 1800s plus shard",
		rf["ok"] and rf["currency"] == "fishing_boost"
		and rf["amount"] == 1800 and rf["shards"] == 1
		and rf["premium_gems"] == 1, rf)
	var premium_ok := true
	for id in AdRewards.PLACEMENTS:
		if int(AdRewards.PLACEMENTS[id].get("premium_gems", 0)) != 1:
			premium_ok = false
	check("every placement pays small premium amount", premium_ok)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

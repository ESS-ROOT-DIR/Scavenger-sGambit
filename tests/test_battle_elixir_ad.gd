extends SceneTree
## Battle elixir + ad premium pins (Micheal 2026-12-18):
## every potion is a battle elixir on the food clock (25 min,
## ad 75/death-only), the meal ad extends elixir time too,
## Extras (+5 premium +10 shards) need starter pack / Remove Ads.
## Run: godot --headless --fixed-fps 60 -s tests/test_battle_elixir_ad.gd

const Meta := preload("res://game/meta.gd")
const AdRewards := preload("res://game/ad_rewards.gd")
const Foods := preload("res://game/foods.gd")

var failures := 0
var checks := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	checks += 1
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Base elixir: same 25-minute clock as food, then expires.
	var m = Meta.new()
	var started: Dictionary = m.start_battle_elixir(100000)
	check("elixir base duration matches food 25 min",
		int(started["duration_sec"]) == Foods.BASE_DURATION_SEC
		and m.active_elixir_until == 100000 + 1500
		and not m.active_elixir_death_only, started)
	check("elixir active inside clock, expired after",
		m.battle_elixir_active(100000 + 1499)
		and not m.battle_elixir_active(100000 + 1500))
	# Drinking again refreshes, never stacks duration.
	m.start_battle_elixir(100500)
	check("redrink refreshes instead of stacking",
		m.active_elixir_until == 100500 + 1500, m.active_elixir_until)
	# Ad extension banked before drinking: 75 min, death only.
	var m2 = Meta.new()
	m2.elixir_double_ready = true
	var boosted: Dictionary = m2.start_battle_elixir(200000)
	check("banked ad extension makes elixir 75 min death-only",
		int(boosted["duration_sec"]) == Foods.AD_DURATION_SEC
		and bool(boosted["death_only"])
		and not m2.elixir_double_ready
		and m2.battle_elixir_active(200000 + 999999), boosted)
	# Death clears; the ready extension is not death state.
	m2.clear_battle_elixir()
	check("death clears active elixir",
		not m2.battle_elixir_active(200000)
		and m2.active_elixir_until == 0)
	# Save roundtrip keeps the elixir clock.
	var m3 = Meta.new()
	m3.farm_wipe_v = 2
	m3.start_battle_elixir(300000)
	m3.elixir_double_ready = true
	var restored = Meta.new()
	restored.apply_parsed(m3.to_dict())
	check("elixir clock survives save roundtrip",
		restored.active_elixir_until == 300000 + 1500
		and restored.elixir_double_ready
		and restored.battle_elixir_active(300100),
		[restored.active_elixir_until, restored.elixir_double_ready])
	# New Game wipe clears active and banked elixir.
	m3.wipe(0, false)
	check("new game wipe clears elixir",
		m3.active_elixir_until == 0 and not m3.elixir_double_ready)
	# Meal ad extends BOTH active food and active elixir.
	var m4 = Meta.new()
	var now := int(Time.get_unix_time_from_system())
	m4.active_food = "basic"
	m4.active_food_until = now + 100
	m4.start_battle_elixir(now)
	var r: Dictionary = m4.claim_ad_reward(
		"farm_meals", "farm", "dev:meal-elixir", true)
	check("meal ad extends food and elixir to death-only",
		bool(r["ok"]) and m4.active_food_death_only
		and m4.active_elixir_death_only
		and m4.active_elixir_until >= now + Foods.AD_DURATION_SEC - 5
		and m4.battle_elixir_active(now + 999999),
		[r, m4.active_elixir_until - now])
	# Meal ad with neither active banks both extensions.
	var m5 = Meta.new()
	r = m5.claim_ad_reward("farm_meals", "farm", "dev:bank-both", true)
	check("meal ad banks food and elixir extensions",
		bool(r["ok"]) and m5.meal_double_ready
		and m5.elixir_double_ready, r)
	# Base rewards pay no premium and no shards; extras are
	# +5 premium +10 shards only with starter pack / Remove Ads
	# (full economy pinned in test_ad_economy.gd).
	var base_clean := true
	for id in AdRewards.PLACEMENTS:
		var label := AdRewards.button_label(
			AdRewards.new_state(), id, "2026-12-18")
		if label.contains("premium") or label.contains("shards"):
			base_clean = false
	check("base ad buttons state no extras", base_clean)
	var m6 = Meta.new()
	var contexts := {"farm_gold": "farm", "farm_gems": "farm",
		"farm_boost": "farm", "farm_fishing": "farm",
		"farm_meals": "farm", "results_gold": "results",
		"results_gems": "results"}
	var paid := 0
	for id in contexts:
		var claim: Dictionary = m6.claim_ad_reward(
			id, contexts[id], "dev:base-" + id, true)
		if bool(claim["ok"]) \
				and int(claim.get("premium_gems", -1)) == 0 \
				and int(claim.get("shards", -1)) == 0:
			paid += 1
	# Gold/gems caps are shared farm+results, so the results
	# claims after farm claims still fit under 5/day and 3/day.
	check("all seven base claims pay no extras",
		paid == 7 and m6.gems == 20 + 20 and m6.shards == 0,
		[paid, m6.gems, m6.shards])
	var gems_before: int = m6.gems
	var rejected: Dictionary = m6.claim_ad_reward(
		"farm_gold", "match", "dev:base-rejected", true)
	check("rejected ad claim pays nothing",
		not bool(rejected["ok"])
		and int(rejected.get("premium_gems", -1)) == 0
		and m6.gems == gems_before, rejected)
	print("battle elixir/ad pin: %d PASS %d FAIL"
		% [checks - failures, failures])
	quit(1 if failures > 0 else 0)

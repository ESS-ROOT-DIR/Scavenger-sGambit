extends SceneTree
## Pre-ship security audit pin: god mode surface, save tamper,
## clock rollback, ad callback namespace, scoreboard persistence.
## Positive controls included: legit sdk claim, legit save
## roundtrip, and a real hit still hurt.
const Meta := preload("res://game/meta.gd")
const AdRewards := preload("res://game/ad_rewards.gd")
const Health := preload("res://addons/combat/health.gd")
const ScoreboardToolkit := preload(
	"res://addons/scoreboard_toolkit/scoreboard_toolkit.gd")
var failures := 0
var checks := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	checks += 1
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1
func _init() -> void:
	# Ad callback: bare fabricated id grants nothing, sdk: does.
	var s := AdRewards.new_state()
	check("bare impression rejected",
		not AdRewards.claim(s, "farm_gold", "farm", "made-up",
			100000, "2026-12-19")["ok"])
	check("sdk impression grants (positive control)",
		AdRewards.claim(s, "farm_gold", "farm", "sdk:real-1",
			100000, "2026-12-19")["ok"])
	# Tampered ad state: negative counts cannot mint claims.
	var tampered := {"day": "2026-12-19", "counts": {"gold": -99},
		"last": {"farm_gold": "x"}, "impressions": [1, "sdk:a", "sdk:a"],
		"last_claim_unix": -5}
	var cleaned := AdRewards.clean_state(tampered)
	check("tampered ad counts clamp to zero",
		int(cleaned["counts"]["gold"]) == 0
		and cleaned["impressions"] == ["sdk:a"], cleaned)
	# Clock rollback across days rejects, state day preserved.
	var s2 := AdRewards.new_state()
	AdRewards.claim(s2, "results_gold", "results", "sdk:d1",
		200000, "2026-12-19")
	var back: Dictionary = AdRewards.claim(s2, "results_gold",
		"results", "sdk:d0", 300000, "2026-12-18")
	check("day rollback rejects and keeps day",
		not back["ok"] and str(s2["day"]) == "2026-12-19", [back, s2])
	# Save tamper: wrong types fall back, unknown unlocks drop,
	# known unlock + currencies survive (positive control).
	var m = Meta.new()
	m.apply_parsed({"gold": {"x": 1}, "gems": [9], "shards": -50,
		"difficulty": "hard", "unlocks": ["iron_skin", "god_mode", 7],
		"classes_won": ["shield", "god"],
		"class_stats": {"shield": {"damage": {"x": 1}, "kills": 3}},
		"ad_boost_until": 9999999999,
		"last_scoreboard": {"Act 1": {"player_damage": 40.0,
			"rival_damage": -5.0, "healing": 10.0, "rival_kills": 2,
			"rivals": {"shield": {"dealt": 5.0, "taken": 40.0,
				"kills": 1, "name": "Iris", "title": "Atlas"}}},
			"Act 99x": {"player_damage": 999.0}, "junk": 3}})
	check("tampered save types fall back",
		m.gold == 0 and m.gems == 0 and m.shards == 0
		and m.difficulty == 0, [m.gold, m.gems, m.shards, m.difficulty])
	check("unknown unlock/class dropped, known kept",
		m.unlocks == ["iron_skin"] and m.classes_won == ["shield"],
		[m.unlocks, m.classes_won])
	check("class stats tamper cleaned, real kills kept",
		int(m.class_stats["shield"]["damage"]) == 0
		and int(m.class_stats["shield"]["kills"]) == 3, m.class_stats)
	# Stacking cap (round 21): three 10-min claims stack
	# to 30, tampered far-future still capped near load.
	check("boost expiry capped near load",
		m.ad_boost_until <= int(Time.get_unix_time_from_system()) + 1800,
		m.ad_boost_until)
	# Scoreboard persistence roundtrip through save dict.
	var totals := ScoreboardToolkit.new().totals(m.last_scoreboard)
	check("last scoreboard cleaned and totals",
		float(totals["player_damage"]) == 40.0
		and float(totals["rival_damage"]) == 0.0
		and int(totals["rival_kills"]) == 2, totals)
	var m2 = Meta.new()
	m2.apply_parsed(m.to_dict())
	check("last scoreboard survives save roundtrip",
		ScoreboardToolkit.new().totals(m2.last_scoreboard) == totals,
		m2.last_scoreboard)
	m2.wipe(0, false)
	check("new game wipe clears last scoreboard",
		m2.last_scoreboard.is_empty())
	# Weekly clock rollback does not re-fire reset.
	var m3 = Meta.new()
	m3.season_week = "season_10"
	m3.shards = 500
	var now := int(Time.get_unix_time_from_system())
	# Force a stored week ahead of the computed current week.
	m3.season_week = "season_%d" % (Meta.SeasonClock.week_index(now) + 5)
	check("weekly rollback keeps shards",
		not m3.apply_weekly_season(now) and m3.shards == 500,
		[m3.season_week, m3.shards])
	# God mode surface: NaN/inf/negative hits cannot heal or
	# NaN the body; a real hit still hurts (positive control).
	var body := Node3D.new()
	root.add_child(body)
	var h = Health.new()
	h.max_health = 100.0
	body.add_child(h)
	h.health = 50.0
	h.take_hit({"damage": NAN, "kind": "slash", "mode": "melee"})
	h.take_hit({"damage": -999.0, "kind": "slash", "mode": "melee"})
	h.add_shield(INF)
	check("nan negative inf cannot god-mode health",
		h.health == 50.0 and h.shield == 0.0, [h.health, h.shield])
	var dealt: float = h.take_hit({"damage": 10.0, "kind": "slash",
		"mode": "melee"})
	check("real hit still hurts (positive control)",
		dealt > 0.0 and h.health < 50.0, [dealt, h.health])
	print("preship security pin: %d PASS %d FAIL" % [checks - failures, failures])
	quit(1 if failures > 0 else 0)

extends SceneTree
## Season progress pins. Standalone so the schema lane's scaffold
## file stays untouched while it integrates gambit/prestige.
## Run: godot --headless -s tests/test_season_progress.gd

const SeasonClock := preload("res://game/season_clock.gd")
const SeasonProgress := preload("res://game/season_progress.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var t0 := SeasonClock.ANCHOR # spring week
	var week := SeasonClock.WEEK_SEC
	var store := {}
	var r := SeasonProgress.record(store, t0, "herbs_harvested", 59)
	check("record increments challenge metric",
		r["count"] == 59 and r["newly_completed"].is_empty(), r)
	r = SeasonProgress.record(store, t0, "herbs_harvested", 1)
	check("completion fires exactly at target",
		r["newly_completed"] == ["spring_sowing"], r)
	r = SeasonProgress.record(store, t0, "herbs_harvested", 10)
	check("completion does not refire past target",
		r["newly_completed"].is_empty() and r["count"] == 70, r)
	var st := SeasonProgress.status(store, t0)
	check("status shows claimable challenge, open bounty",
		st["challenge"]["claimable"] and st["challenge"]["complete"]
		and not st["bounty"]["complete"]
		and st["challenge"]["reward_shards"] == 120, st)
	var reward := SeasonProgress.claim(store, t0, "challenge")
	check("claim pays table reward once",
		reward.get("shards", 0) == 120
		and SeasonProgress.claim(store, t0, "challenge").is_empty(),
		reward)
	check("incomplete bounty claim pays nothing",
		SeasonProgress.claim(store, t0, "bounty").is_empty())
	SeasonProgress.record(store, t0, "ember_koi", 1)
	var all := SeasonProgress.claim_all(store, t0)
	check("claim_all pays remaining bounty in embers",
		all.size() == 1 and all[0].get("embers", 0) == 25, all)
	# Week isolation: summer starts clean, spring entry untouched.
	var summer := SeasonProgress.status(store, t0 + week)
	check("new week isolated from last season progress",
		summer["season"] == "summer"
		and summer["challenge"]["progress"] == 0
		and store.size() == 2, summer)
	SeasonProgress.record(store, t0 + week, "acts_cleared", 12)
	check("summer challenge completes on its own metric",
		SeasonProgress.status(store, t0 + week)["challenge"]["complete"])
	check("spring progress survives summer recording",
		SeasonProgress.status(store, t0)["challenge"]["progress"] == 70)
	# Non-table metrics store without completing anything.
	var odd := SeasonProgress.record(store, t0, "deaths", 3)
	check("off-table metric stored, completes nothing",
		odd["count"] == 3 and odd["newly_completed"].is_empty())
	check("negative increment ignored",
		SeasonProgress.record(store, t0, "deaths", -5)["count"] == 3)
	# Pruning: keep 8 weeks, current always kept.
	var old := {}
	for w in range(12):
		SeasonProgress.record(old, t0 + w * week, "acts_cleared", 1)
	var removed := SeasonProgress.prune(old, t0 + 11 * week)
	check("prune drops weeks older than keep window",
		removed == 4 and old.size() == 8, [removed, old.size()])
	check("prune never drops current week",
		old.has(SeasonClock.progress_key(t0 + 11 * week)))
	# Expired unclaimed warning before prune eats a reward.
	var stale := {}
	SeasonProgress.record(stale, t0, "herbs_harvested", 60)
	var expired := SeasonProgress.expired_unclaimed(
		stale, t0 + 20 * week)
	check("expired unclaimed surfaces completed old reward",
		expired.size() == 1 and expired[0]["id"] == "spring_sowing",
		expired)
	SeasonProgress.claim(stale, t0, "challenge")
	check("claimed reward no longer expired-unclaimed",
		SeasonProgress.expired_unclaimed(stale, t0 + 20 * week).is_empty())
	# Clean: malformed entries and metrics dropped, good kept.
	var cleaned := SeasonProgress.clean({
		"season_5": {"week": 5, "season": "summer",
			"metrics": {"acts_cleared": 3, "junk": -2},
			"claimed": {"challenge": true}},
		"nonsense": {"week": 1},
		"season_6": "not a dict",
	})
	check("clean keeps well-formed, drops malformed",
		cleaned.size() == 1
		and cleaned["season_5"]["metrics"] == {"acts_cleared": 3}
		and cleaned["season_5"]["claimed"]["challenge"], cleaned)
	check("clean of non-dict is empty store",
		SeasonProgress.clean(null).is_empty()
		and SeasonProgress.clean(42).is_empty())
	# Save round trip through JSON.
	var parsed: Variant = JSON.parse_string(JSON.stringify(store))
	check("store survives JSON round trip",
		SeasonProgress.status(parsed, t0)["challenge"]["claimed"]
		and SeasonProgress.status(parsed, t0)["bounty"]["claimed"])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

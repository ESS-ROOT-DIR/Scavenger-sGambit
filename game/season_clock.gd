extends RefCounted
## Season clock (Micheal, 2026-12-15): 1 IRL week = 1 season =
## 3 in-game months. 4 seasons = 12 in-game months per 4 IRL weeks.
## Pure calendar math off unix time, Monday-anchored UTC, so every
## player shares the same season, bounties, and rotating act with
## zero server and zero save state. Consumers read; nobody writes.

const WEEK_SEC := 7 * 86400
const MONTH_SEC := WEEK_SEC / 3 ## 56 hours per in-game month
const YEAR_SEC := 4 * WEEK_SEC ## 28 IRL days per in-game year
const ANCHOR := 345600 ## Mon 1970-01-05 00:00 UTC
const SEASONS := ["spring", "summer", "autumn", "winter"]
const MONTH_NAMES := ["Thaw", "Seed", "Bloom", "Sun", "Ember", "Harvest",
	"Gold", "Reap", "Ash", "Frost", "Dark", "Hearth"]

## Seasonal farm/weather character. Weather front reads the bias
## weights; farm reads growth. Winter is the hard season on purpose.
const EFFECTS := {
	"spring": {"growth_mult": 1.25, "weather_bias": {"clear": 40, "rain": 40, "fog": 15, "storm": 5}},
	"summer": {"growth_mult": 1.0, "weather_bias": {"clear": 65, "rain": 15, "fog": 5, "storm": 15}},
	"autumn": {"growth_mult": 1.1, "weather_bias": {"clear": 40, "rain": 25, "fog": 30, "storm": 5}},
	"winter": {"growth_mult": 0.6, "weather_bias": {"clear": 45, "rain": 10, "fog": 25, "storm": 20}},
}

## One challenge + one bounty per season, metrics the game already
## counts (runs, kills, fish, herbs, shards, acts). Rewards in
## shards/embers, bragging-tier, never power the store could sell.
const CHALLENGES := {
	"spring": {"id": "spring_sowing", "title": "Sow the Season",
		"metric": "herbs_harvested", "target": 60, "reward_shards": 120},
	"summer": {"id": "summer_storms", "title": "Ride the Storms",
		"metric": "acts_cleared", "target": 12, "reward_shards": 150},
	"autumn": {"id": "autumn_reap", "title": "Reap What Rivals Sow",
		"metric": "rival_kills", "target": 25, "reward_shards": 150},
	"winter": {"id": "winter_hearth", "title": "Keep the Hearth",
		"metric": "fish_caught", "target": 40, "reward_shards": 180},
}
const BOUNTIES := {
	"spring": {"id": "spring_koi", "title": "First Koi of Thaw",
		"metric": "ember_koi", "target": 1, "reward_embers": 25},
	"summer": {"id": "summer_apex", "title": "Apex in the Heat",
		"metric": "apex_kills", "target": 1, "reward_embers": 40},
	"autumn": {"id": "autumn_gifts", "title": "Feed a Rival",
		"metric": "gifts_given", "target": 5, "reward_embers": 25},
	"winter": {"id": "winter_nemesis", "title": "Face the Long Dark",
		"metric": "nemesis_encounters", "target": 3, "reward_embers": 40},
}

## Game starts in spring regardless of real date (Micheal): the
## save's first-launch unix becomes the season epoch, spring week
## one, seasons turn every 7 real days from there. Set once on
## load from meta.season_start_unix; default 0 = legacy anchor.
static var epoch_offset := 0
static func set_spring_start(start_unix: int) -> void:
	epoch_offset = start_unix - ANCHOR if start_unix > 0 else 0

## Weeks since anchor; the one number everything derives from.
static func week_index(unix_sec: int) -> int:
	return int(floor(float(unix_sec - ANCHOR - epoch_offset) / float(WEEK_SEC)))

static func at(unix_sec: int) -> Dictionary:
	var w := week_index(unix_sec)
	var into_week := (unix_sec - ANCHOR - epoch_offset) - w * WEEK_SEC
	var season_idx := ((w % 4) + 4) % 4
	var month_in_season := clampi(into_week / MONTH_SEC, 0, 2)
	var month := season_idx * 3 + month_in_season
	return {
		"week": w,
		"year": int(floor(float(w) / 4.0)) + 1,
		"season": SEASONS[season_idx],
		"season_index": season_idx,
		"month": month + 1,
		"month_name": MONTH_NAMES[month],
		"month_in_season": month_in_season + 1,
		"day_in_season": into_week / 86400 + 1,
		"season_progress": float(into_week) / float(WEEK_SEC),
		"season_ends_in_sec": WEEK_SEC - into_week,
		"featured_act": season_idx + 1,
	}

static func season_of(unix_sec: int) -> String:
	return str(at(unix_sec).season)

static func effects_of(unix_sec: int) -> Dictionary:
	return EFFECTS[season_of(unix_sec)]

static func challenge_of(unix_sec: int) -> Dictionary:
	return CHALLENGES[season_of(unix_sec)]

static func bounty_of(unix_sec: int) -> Dictionary:
	return BOUNTIES[season_of(unix_sec)]

## Rotating weekly act: spring features Act 1 ... winter Act 4, so a
## full in-game year walks the whole run. Featured act pays its
## bonus; other acts stay open, rotation is a spotlight not a lock.
static func featured_act(unix_sec: int) -> int:
	return int(at(unix_sec).featured_act)

static func act_bonus_mult(unix_sec: int, act: int) -> float:
	return 1.5 if act == featured_act(unix_sec) else 1.0

## Save-schema keys for whoever wires progress: one dict per season
## week, keyed by week index, so last season's progress never bleeds
## into this one and old entries prune by age.
static func progress_key(unix_sec: int) -> String:
	return "season_%d" % week_index(unix_sec)

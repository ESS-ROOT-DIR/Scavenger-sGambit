extends SceneTree
## Standalone pins: game/mailbox_digest.gd
## Run: godot --headless -s tests/test_mailbox_digest.gd
const Digest := preload("res://game/mailbox_digest.gd")
const Forecast := preload("res://game/farm_forecast.gd")
const VisitPlan := preload("res://game/rival_visit_plan.gd")
const SeasonClock := preload("res://game/season_clock.gd")
const FarmWeather := preload("res://game/farm_weather.gd")
const RivalFarms := preload("res://game/rival_farms.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var state := RivalFarms.fresh(4242)
	var friend := RivalFarms.rival_with(4242, "friendly")
	state[friend].friendship = 900
	var today := FarmWeather.day_index(int(Time.get_unix_time_from_system()))
	var d := Digest.digest(state, 4242, today)
	# Positive controls against source modules.
	var fc := Forecast.rows(4242, today, 2)
	check("digest weather equals forecast roll",
		str(d.weather) == str(fc[0].weather)
		and str(d.weather) == FarmWeather.weather_for(4242, today)
		and str(d.tomorrow_weather) == str(fc[1].weather))
	check("digest season and act match game-day season",
		str(d.season) == FarmWeather.season_of_day(today)
		and int(d.featured_act) == FarmWeather.season_index_of_day(today) + 1
		and str(d.challenge_id)
			== str(SeasonClock.CHALLENGES[str(d.season)].id))
	# Visit rows match visit plan, and actually occur some day.
	var match_ok := true
	var saw_visit := false
	for offset in 60:
		var day := today + offset
		var dd := Digest.digest(state, 4242, day)
		var plan_rows := VisitPlan.rows(state, 4242, day, 1)
		if dd.visits.size() != plan_rows.size():
			match_ok = false
		for i in dd.visits.size():
			if dd.visits[i] != plan_rows[i]:
				match_ok = false
		if not dd.visits.is_empty():
			saw_visit = true
	check("digest visit rows match visit plan", match_ok)
	check("digest visits actually occur", saw_visit)
	# Storm day plainly named: find one seeded.
	var storm_named := false
	var storm_seen := false
	for offset in 120:
		var dd := Digest.digest(state, 4242, today + offset)
		if bool(dd.storm):
			storm_seen = true
			for line in dd.lines:
				if str(line).begins_with("Storm day"):
					storm_named = true
	check("digest storm day named", storm_seen and storm_named)
	# No duplicate mail kinds, digest entry first.
	var kinds_ok := true
	for offset in 30:
		var dd := Digest.digest(state, 4242, today + offset)
		var seen := {}
		for m in dd.mail:
			if seen.has(m.kind):
				kinds_ok = false
			seen[m.kind] = true
		if str(dd.mail[0].kind) != "digest":
			kinds_ok = false
	check("digest mail kinds deduped", kinds_ok)
	check("digest same seed identical", Digest.digest(state, 4242, today) == d)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

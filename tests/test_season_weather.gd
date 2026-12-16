extends SceneTree
## Standalone pins: season bias folded into farm_weather.
## Run: godot --headless -s tests/test_season_weather.gd
const FarmWeather := preload("res://game/farm_weather.gd")
const SeasonClock := preload("res://game/season_clock.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _share(season: String, kind: String, days: int) -> float:
	var hits := 0
	for d in days:
		if FarmWeather.weather_for(4242, 20000 + d, season) == kind:
			hits += 1
	return float(hits) / float(days)

func _init() -> void:
	# Weights are the EFFECTS table, exactly, every season.
	var exact := true
	var sums_ok := true
	for season in SeasonClock.SEASONS:
		if FarmWeather.weights_for(season) != SeasonClock.EFFECTS[season].weather_bias:
			exact = false
		var total := 0
		for kind in FarmWeather.weights_for(season):
			total += int(FarmWeather.weights_for(season)[kind])
		if total != 100:
			sums_ok = false
	check("season weather weights match EFFECTS table", exact)
	check("season weather weights sum 100", sums_ok)
	check("season weather unknown season falls back",
		int(FarmWeather.weights_for("bogus").clear) == 50)
	# Positive control: seasons actually shift the distribution.
	var n := 4000
	var spring_rain := _share("spring", "rain", n)
	var summer_rain := _share("summer", "rain", n)
	var summer_clear := _share("summer", "clear", n)
	var winter_clear := _share("winter", "clear", n)
	var winter_storm := _share("winter", "storm", n)
	var spring_storm := _share("spring", "storm", n)
	var autumn_fog := _share("autumn", "fog", n)
	var summer_fog := _share("summer", "fog", n)
	check("season weather spring rain-heavy", spring_rain > summer_rain + 0.1,
		[spring_rain, summer_rain])
	check("season weather summer clearest", summer_clear > winter_clear + 0.1,
		[summer_clear, winter_clear])
	check("season weather winter storm-heavy", winter_storm > spring_storm + 0.05,
		[winter_storm, spring_storm])
	check("season weather autumn fog-heavy", autumn_fog > summer_fog + 0.1,
		[autumn_fog, summer_fog])
	# Shares track the table, not just direction.
	check("season weather spring rain near 40pct", absf(spring_rain - 0.40) < 0.04, spring_rain)
	check("season weather winter storm near 20pct", absf(winter_storm - 0.20) < 0.04, winter_storm)
	# Derived season: weather_for without season uses the day's season.
	var day := FarmWeather.day_index(int(Time.get_unix_time_from_system()))
	check("season weather derived season matches forced",
		FarmWeather.weather_for(4242, day)
		== FarmWeather.weather_for(4242, day, FarmWeather.season_of_day(day)))
	check("season weather deterministic",
		FarmWeather.weather_for(4242, day, "winter")
		== FarmWeather.weather_for(4242, day, "winter"))
	# Forecast lookahead is exact and crosses seasons honestly.
	var fc := FarmWeather.forecast(4242, day, 14)
	var fc_ok := fc.size() == 14
	for entry in fc:
		if str(entry.weather) != FarmWeather.weather_for(4242, int(entry.day)):
			fc_ok = false
		if str(entry.season) != FarmWeather.season_of_day(int(entry.day)):
			fc_ok = false
	check("season weather forecast exact 14d", fc_ok)
	var seasons_seen := {}
	for entry in FarmWeather.forecast(4242, day, 200):
		seasons_seen[entry.season] = true
	check("season weather forecast crosses seasons", seasons_seen.size() >= 3,
		seasons_seen.keys())
	# Regression: a season is 84 GAME days (12 per real day, one
	# real week), anchored at the spring-start game day. Feeding
	# the game day to the real-time clock cycled seasons every
	# 7 game days, about 14 real hours.
	var start_day := 21000
	SeasonClock.set_spring_start(start_day * 86400 + 2 * 3600)
	check("season 84 game days spring then summer",
		FarmWeather.season_of_day(start_day) == "spring"
		and FarmWeather.season_of_day(start_day + 83) == "spring"
		and FarmWeather.season_of_day(start_day + 84) == "summer"
		and FarmWeather.season_of_day(start_day + 252) == "winter"
		and FarmWeather.season_of_day(start_day + 336) == "spring")
	check("season month 28 game days each",
		FarmWeather.month_name_of_day(start_day) == "Thaw"
		and FarmWeather.month_name_of_day(start_day + 28) == "Seed"
		and FarmWeather.month_name_of_day(start_day + 84) == "Sun")
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

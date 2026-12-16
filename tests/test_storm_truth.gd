extends SceneTree
## Storm truth check, standalone. Live storm days produce stated
## effects, rain days do not produce storm-only effects.
## Run: godot --headless -s tests/test_storm_truth.gd

const FarmWeather := preload("res://game/farm_weather.gd")
const SeasonClock := preload("res://game/season_clock.gd")
const Growth := preload("res://game/farm_growth_weather.gd")
const ForecastPanel := preload("res://game/forecast_panel.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	SeasonClock.set_spring_start(1798000000)
	var start_day := FarmWeather.spring_start_day()
	# Scan across spring into summer for live storm and rain days.
	var storm_days: Array = []
	var rain_days: Array = []
	for d in 168:
		var day := start_day + d
		match FarmWeather.weather_for(4242, day):
			"storm":
				storm_days.append(day)
			"rain":
				rain_days.append(day)
	check("live storm days exist across boundary", storm_days.size() > 0, storm_days.size())
	check("live rain days exist across boundary", rain_days.size() > 0, rain_days.size())
	var storm_ok := true
	for day in storm_days:
		var e := FarmWeather.effects("storm", "day")
		if bool(e.auto_water) or not bool(e.rare_fish):
			storm_ok = false
		if absf(float(e.growth_mult) - 0.5) > 0.0001:
			storm_ok = false
		# Tend drag: storm weather mult below clear, clamped in farm.
		if Growth.weather_mult("storm") >= Growth.weather_mult("clear"):
			storm_ok = false
		if Growth.rate_for_day(4242, day) >= Growth.rate(
				FarmWeather.season_of_day(day), "clear", "day"):
			storm_ok = false
		var row: Dictionary = ForecastPanel.rows(4242, day, 1)[0]
		if not bool(row.is_storm) or bool(row.auto_water):
			storm_ok = false
	check("storm days: no auto-water, rare fish, growth halved, tend drag", storm_ok)
	var rain_ok := true
	for day in rain_days:
		var e := FarmWeather.effects("rain", "day")
		if not bool(e.auto_water) or bool(e.rare_fish):
			rain_ok = false
		if absf(float(e.growth_mult) - 1.5) > 0.0001:
			rain_ok = false
		if Growth.weather_mult("rain") <= Growth.weather_mult("clear"):
			rain_ok = false
		var row: Dictionary = ForecastPanel.rows(4242, day, 1)[0]
		if bool(row.is_storm) or not bool(row.is_rain):
			rain_ok = false
	check("rain days: auto-water, no storm-only rare fish, growth boosted", rain_ok)
	# Storm shower window never auto-waters via rain path.
	var storm_day: int = storm_days[0]
	check("storm day has no rain window",
		FarmWeather.rain_window(4242, storm_day).is_empty())
	check("storm day rain hours zero",
		FarmWeather.rain_hours_between(4242,
			storm_day * FarmWeather.DAY_SEC,
			(storm_day + 1) * FarmWeather.DAY_SEC) == 0.0)
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

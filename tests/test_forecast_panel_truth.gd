extends SceneTree
## Forecast panel vs live weather truth, standalone.
## Run: godot --headless -s tests/test_forecast_panel_truth.gd

const ForecastPanel := preload("res://game/forecast_panel.gd")
const FarmWeather := preload("res://game/farm_weather.gd")
const SeasonClock := preload("res://game/season_clock.gd")
const Growth := preload("res://game/farm_growth_weather.gd")
const Forecast := preload("res://game/farm_forecast.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	SeasonClock.set_spring_start(1798000000)
	var start_day := FarmWeather.spring_start_day()
	# Window crossing spring into summer.
	var from_day := start_day + 81
	var panel := ForecastPanel.rows(4242, from_day)
	var live := Forecast.rows(4242, from_day)
	check("panel seven rows across boundary", panel.size() == 7)
	var weather_ok := true
	var season_ok := true
	var flag_ok := true
	var tend_ok := true
	for i in panel.size():
		var day := from_day + i
		var live_weather := FarmWeather.weather_for(4242, day)
		if str(panel[i].weather) != live_weather:
			weather_ok = false
		if str(panel[i].weather) != str(live[i].weather):
			weather_ok = false
		if str(panel[i].season) != FarmWeather.season_of_day(day):
			season_ok = false
		if bool(panel[i].is_rain) != (live_weather == "rain"):
			flag_ok = false
		if bool(panel[i].is_storm) != (live_weather == "storm"):
			flag_ok = false
		if bool(panel[i].auto_water) != bool(
				FarmWeather.effects(live_weather, "day").auto_water):
			flag_ok = false
		if absf(float(panel[i].tend_rate) - Growth.rate(
				FarmWeather.season_of_day(day), live_weather, "day")) > 0.0001:
			tend_ok = false
	check("panel weather matches live roll", weather_ok)
	check("panel season matches live season", season_ok)
	check("rain storm auto-water flags match live", flag_ok)
	check("tend rate matches live growth math", tend_ok)
	check("boundary seasons spring then summer",
		panel[0].season == "spring" and panel[6].season == "summer",
		[panel[0].season, panel[6].season])
	# Best tend day against live math recomputed here.
	var live_best_offset := -1
	var live_best_rate := -1.0
	for i in 7:
		var day := from_day + i
		var rate := Growth.rate(FarmWeather.season_of_day(day),
			FarmWeather.weather_for(4242, day), "day")
		if rate > live_best_rate:
			live_best_rate = rate
			live_best_offset = i
	var marked_offset := -1
	for row in panel:
		if bool(row.best_tend):
			marked_offset = int(row.offset)
	check("best tend day matches live math", marked_offset == live_best_offset,
		[marked_offset, live_best_offset])
	# Positive control: rain auto-water days exist in some window
	# and panel flags them; scan a season for a rain day.
	var rain_found := false
	for d in 84:
		if FarmWeather.weather_for(4242, start_day + d) == "rain":
			var one := ForecastPanel.rows(4242, start_day + d, 1)
			rain_found = bool(one[0].is_rain) and bool(one[0].auto_water)
			break
	check("live rain day flagged auto-water", rain_found)
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

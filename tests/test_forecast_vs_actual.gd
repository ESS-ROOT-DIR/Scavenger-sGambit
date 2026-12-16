extends SceneTree
## Forecast vs actual truth, standalone.
const ForecastPanel := preload("res://game/forecast_panel.gd")
const FarmWeather := preload("res://game/farm_weather.gd")
const SeasonClock := preload("res://game/season_clock.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	SeasonClock.set_spring_start(1798000000)
	var start_day := FarmWeather.spring_start_day()
	# Forecast issued day 0, actual weather arrives day by day.
	var forecast := ForecastPanel.rows(4242, start_day, 7)
	var matches := true
	for i in 7:
		var actual := FarmWeather.weather_for(4242, start_day + i)
		if str(forecast[i].weather) != actual:
			matches = false
	check("forecast matches actual spring week", matches)
	check("spring start season", forecast[0].season == "spring")
	# Across 84-day season boundary.
	var late := ForecastPanel.rows(4242, start_day + 81, 7)
	var late_ok := true
	for i in 7:
		if str(late[i].weather) != FarmWeather.weather_for(4242, start_day + 81 + i):
			late_ok = false
	check("forecast matches actual across boundary", late_ok)
	check("84-day season boundary in rows", late[2].season == "spring" and late[3].season == "summer", [late[2].season, late[3].season])
	# Mismatch positive control: wrong seed forecast fails vs actual.
	var wrong := ForecastPanel.rows(999, start_day, 7)
	var wrong_matches := true
	for i in 7:
		if str(wrong[i].weather) != FarmWeather.weather_for(4242, start_day + i):
			wrong_matches = false
	check("mismatch positive control fails", not wrong_matches)
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

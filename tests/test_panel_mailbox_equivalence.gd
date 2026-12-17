extends SceneTree
## Panel vs live mailbox forecast equivalence, standalone.
const ForecastPanel := preload("res://game/forecast_panel.gd")
const Forecast := preload("res://game/farm_forecast.gd")
const FarmWeather := preload("res://game/farm_weather.gd")
const SeasonClock := preload("res://game/season_clock.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	SeasonClock.set_spring_start(1798000000)
	var start_day := FarmWeather.spring_start_day()
	var panel := ForecastPanel.rows(4242, start_day, 7)
	var live := Forecast.rows(4242, start_day, 7)
	var equiv := true
	for i in 7:
		if str(panel[i].weather) != str(live[i].weather): equiv = false
		if str(panel[i].season) != str(live[i].season): equiv = false
		if str(panel[i].hint) != str(live[i].hint): equiv = false
		if bool(panel[i].auto_water) != bool(live[i].auto_water): equiv = false
	check("panel rows equivalent live mailbox rows", equiv)
	var tomorrow := Forecast.tomorrow(4242, start_day)
	check("panel tomorrow equals mailbox tomorrow",
		str(panel[1].weather) == str(tomorrow.weather))
	var wrong := ForecastPanel.rows(999, start_day, 7)
	var mismatch := false
	for i in 7:
		if str(wrong[i].weather) != str(live[i].weather): mismatch = true
	check("mismatch positive control", mismatch)
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

extends SceneTree
## Forecast wire packet refresh pins, standalone.
const ForecastPanel := preload("res://game/forecast_panel.gd")
const FarmWeather := preload("res://game/farm_weather.gd")
const SeasonClock := preload("res://game/season_clock.gd")
const Growth := preload("res://game/farm_growth_weather.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	SeasonClock.set_spring_start(1798000000)
	var start_day := FarmWeather.spring_start_day()
	var rows := ForecastPanel.rows(4242, start_day + 30, 7)
	var ok := true
	for i in rows.size():
		if str(rows[i].weather) != FarmWeather.weather_for(4242, start_day + 30 + i):
			ok = false
		if str(rows[i].season) != FarmWeather.season_of_day(start_day + 30 + i):
			ok = false
	check("forecast days match live seeded weather", ok)
	var swapped := ForecastPanel.rows(777, start_day + 30, 7)
	check("swapped seed differs", JSON.stringify(swapped) != JSON.stringify(rows))
	check("night never affects hoeing weather mult",
		Growth.weather_mult("rain") == float(FarmWeather.effects("rain", "night").growth_mult)
		and Growth.weather_mult("storm") == float(FarmWeather.effects("storm", "night").growth_mult))
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

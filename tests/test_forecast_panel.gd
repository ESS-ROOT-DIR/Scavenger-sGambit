extends SceneTree
## Forecast panel pins, standalone.
## Run: godot --headless -s tests/test_forecast_panel.gd

const ForecastPanel := preload("res://game/forecast_panel.gd")
const FarmWeather := preload("res://game/farm_weather.gd")
const SeasonClock := preload("res://game/season_clock.gd")
const Growth := preload("res://game/farm_growth_weather.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	SeasonClock.set_spring_start(1798000000)
	var start_day := FarmWeather.spring_start_day()
	var a := ForecastPanel.rows(4242, start_day)
	var b := ForecastPanel.rows(4242, start_day)
	check("seven rows", a.size() == 7)
	check("same seed start identical rows", JSON.stringify(a) == JSON.stringify(b))
	var c := ForecastPanel.rows(999, start_day)
	check("different seed changes a row", JSON.stringify(a) != JSON.stringify(c))
	var best_count := 0
	var best_rate := -1.0
	var marked_rate := -1.0
	for row in a:
		best_rate = maxf(best_rate, float(row.tend_rate))
		if bool(row.best_tend):
			best_count += 1
			marked_rate = float(row.tend_rate)
	check("exactly one best tend marker", best_count == 1)
	check("best marker on fastest tend day", absf(marked_rate - best_rate) < 0.0001)
	check("labels today tomorrow", a[0].day_label == "Today" and a[1].day_label == "Tomorrow")
	check("spring start day one", a[0].season == "spring" and int(a[0].season_day) == 1)
	var boundary := ForecastPanel.rows(4242, start_day + 83, 2)
	check("day 83 spring day 84 summer",
		boundary[0].season == "spring" and boundary[1].season == "summer",
		[boundary[0].season, boundary[1].season])
	var flags_ok := true
	for row in a:
		if bool(row.is_rain) != (str(row.weather) == "rain"):
			flags_ok = false
		if bool(row.is_storm) != (str(row.weather) == "storm"):
			flags_ok = false
		if str(row.weather_icon_id) == "":
			flags_ok = false
	check("rain storm flags and icon ids", flags_ok)
	check("tend rate single sourced",
		absf(float(a[0].tend_rate) - Growth.rate(str(a[0].season), str(a[0].weather), "day")) < 0.0001)
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

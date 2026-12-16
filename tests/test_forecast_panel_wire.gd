extends SceneTree
## Forecast panel wire safety: open/close purity, day refresh.
## Run: godot --headless -s tests/test_forecast_panel_wire.gd

const ForecastPanel := preload("res://game/forecast_panel.gd")
const FarmWeather := preload("res://game/farm_weather.gd")
const SeasonClock := preload("res://game/season_clock.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	SeasonClock.set_spring_start(1798000000)
	var start_day := FarmWeather.spring_start_day()
	# Open/close simulation: rows read is pure, weather state
	# (seeded rolls, epoch) identical before and after.
	var before_weather: Array = []
	for d in 7:
		before_weather.append(FarmWeather.weather_for(4242, start_day + d))
	var epoch_before := SeasonClock.epoch_offset
	var opened := ForecastPanel.rows(4242, start_day)
	var title := ForecastPanel.title(4242, start_day)
	var closed_rows := ForecastPanel.rows(4242, start_day)
	var after_weather: Array = []
	for d in 7:
		after_weather.append(FarmWeather.weather_for(4242, start_day + d))
	check("open close does not mutate weather", before_weather == after_weather)
	check("open close does not mutate epoch", SeasonClock.epoch_offset == epoch_before)
	check("reopen same day same rows",
		JSON.stringify(opened) == JSON.stringify(closed_rows) and title != "")
	# Day rollover refresh: rows shift, today becomes old tomorrow.
	var next_day := ForecastPanel.rows(4242, start_day + 1)
	check("rollover today is old tomorrow weather",
		str(next_day[0].weather) == str(opened[1].weather)
		and int(next_day[0].day) == int(opened[1].day))
	check("rollover rows not stale",
		JSON.stringify(next_day) != JSON.stringify(opened))
	# Positive control: changed seed changes rows.
	var other := ForecastPanel.rows(777, start_day)
	check("changed seed changes rows",
		JSON.stringify(other) != JSON.stringify(opened))
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

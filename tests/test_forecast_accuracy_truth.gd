extends SceneTree
## Forecast accuracy truth, standalone.
## Run: godot --headless -s tests/test_forecast_accuracy_truth.gd

const Forecast := preload("res://game/farm_forecast.gd")
const ForecastPanel := preload("res://game/forecast_panel.gd")
const Digest := preload("res://game/mailbox_digest.gd")
const FarmWeather := preload("res://game/farm_weather.gd")
const SeasonClock := preload("res://game/season_clock.gd")
const RivalState := preload("res://game/rival_state.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	SeasonClock.set_spring_start(1798000000)
	var start_day := FarmWeather.spring_start_day()
	var from_day := start_day + 81 # crosses spring into summer
	var rows := Forecast.rows(4242, from_day, 7)
	var accurate := true
	for i in rows.size():
		if str(rows[i].weather) != FarmWeather.weather_for(4242, from_day + i):
			accurate = false
		if str(rows[i].season) != FarmWeather.season_of_day(from_day + i):
			accurate = false
	check("7-day forecast matches seeded generation", accurate)
	check("boundary crossed spring to summer",
		rows[0].season == "spring" and rows[6].season == "summer")
	var reread := Forecast.rows(4242, from_day, 7)
	check("re-read same day identical", JSON.stringify(rows) == JSON.stringify(reread))
	var shifted := Forecast.rows(4243, from_day, 7)
	check("shifted seed different forecast",
		JSON.stringify(shifted) != JSON.stringify(rows))
	# Mailbox digest tomorrow line matches seeded tomorrow.
	var state := RivalState.build(4242, {})
	var digest := Digest.digest(state, 4242, from_day)
	check("digest today weather accurate",
		str(digest.weather) == FarmWeather.weather_for(4242, from_day))
	check("digest tomorrow weather accurate",
		str(digest.tomorrow_weather) == FarmWeather.weather_for(4242, from_day + 1))
	var panel := ForecastPanel.rows(4242, from_day, 7)
	var panel_ok := true
	for i in panel.size():
		if str(panel[i].weather) != str(rows[i].weather):
			panel_ok = false
	check("panel forecast equals mailbox forecast", panel_ok)
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

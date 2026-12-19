extends SceneTree
## Mailbox tomorrow-line truth, standalone.
const Forecast := preload("res://game/farm_forecast.gd")
const FarmWeather := preload("res://game/farm_weather.gd")
const SeasonClock := preload("res://game/season_clock.gd")
const ForecastPanel := preload("res://game/forecast_panel.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	SeasonClock.set_spring_start(1798000000)
	var start_day := FarmWeather.spring_start_day()
	var ok := true
	for d in 84:
		var fc := Forecast.tomorrow(4242, start_day + d)
		if str(fc.weather) != FarmWeather.weather_for(4242, start_day + d + 1):
			ok = false
	check("tomorrow line matches seeded tomorrow all spring", ok)
	# Wrong-day positive control: tomorrow differs from today somewhere.
	var differs := false
	for d in 84:
		if FarmWeather.weather_for(4242, start_day + d + 1) != FarmWeather.weather_for(4242, start_day + d):
			differs = true
	check("wrong day control differs", differs)
	var farm_text := FileAccess.get_file_as_string("res://game/farm.gd")
	var digest_text := FileAccess.get_file_as_string(
		"res://game/mailbox_digest.gd")
	# Tomorrow rides the mailbox digest (today+tomorrow rows),
	# enqueued on farm entry; no FarmForecast.tomorrow call.
	check("mailbox tomorrow wired via digest",
		farm_text.contains("Digest.digest(")
		and digest_text.contains("Forecast.rows(world_seed, day, 2)")
		and digest_text.contains("Tomorrow: %s. %s"))
	# Forecast panel is dormant by design: farm never wires it,
	# its 7 rows stay pure data with the seeded title.
	check("forecast panel dormant pure 7-row data",
		not farm_text.contains("ForecastPanel")
		and ForecastPanel.rows(4242, start_day, 7).size() == 7
		and ForecastPanel.title(4242, start_day).begins_with(
			"7-day forecast"))
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

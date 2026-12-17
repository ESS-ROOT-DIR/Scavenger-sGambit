extends SceneTree
## Mailbox forecast accuracy current tree, standalone.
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
	# Every 7-day window start across spring into summer.
	var windows := 0
	var accurate := true
	for start in range(0, 84, 7):
		windows += 1
		var rows := Forecast.rows(4242, start_day + start, 7)
		for i in 7:
			if str(rows[i].weather) != FarmWeather.weather_for(4242, start_day + start + i):
				accurate = false
	check("mailbox 7-day rows match actual across season", accurate, windows)
	check("windows covered", windows == 12, windows)
	var wrong := Forecast.rows(999, start_day, 7)
	var mismatch := false
	for i in 7:
		if str(wrong[i].weather) != FarmWeather.weather_for(4242, start_day + i):
			mismatch = true
	check("wrong seed positive control", mismatch)
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

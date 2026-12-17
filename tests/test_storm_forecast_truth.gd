extends SceneTree
## Storm fish + mailbox forecast truth, standalone.
const FarmWeather := preload("res://game/farm_weather.gd")
const Forecast := preload("res://game/farm_forecast.gd")
const SeasonClock := preload("res://game/season_clock.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	SeasonClock.set_spring_start(1798000000)
	var start_day := FarmWeather.spring_start_day()
	check("storm rare fish window", bool(FarmWeather.effects("storm", "day").rare_fish))
	check("storm stalls plots", float(FarmWeather.effects("storm", "day").growth_mult) < 1.0)
	var rows := Forecast.rows(4242, start_day, 7)
	var ok := true
	for i in 7:
		if str(rows[i].weather) != FarmWeather.weather_for(4242, start_day + i):
			ok = false
		if bool(rows[i].rare_fish) != bool(FarmWeather.effects(str(rows[i].weather), "day").rare_fish):
			ok = false
	check("7-day forecast matches seeded weather and fish", ok)
	var wrong := Forecast.rows(999, start_day, 7)
	var mismatch := false
	for i in 7:
		if str(wrong[i].weather) != FarmWeather.weather_for(4242, start_day + i):
			mismatch = true
	check("wrong seed positive control", mismatch)
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

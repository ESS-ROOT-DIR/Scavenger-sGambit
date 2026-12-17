extends SceneTree
## Rare fish flag source truth, standalone.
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
	check("storm day rare fish", bool(FarmWeather.effects("storm", "day").rare_fish))
	check("clear day no rare fish", not bool(FarmWeather.effects("clear", "day").rare_fish))
	check("rain day no rare fish", not bool(FarmWeather.effects("rain", "day").rare_fish))
	check("fog day no rare fish", not bool(FarmWeather.effects("fog", "day").rare_fish))
	check("night rare fish any weather", bool(FarmWeather.effects("clear", "night").rare_fish))
	# Forecast rows agree with effects source all spring.
	var agree := true
	var rows := Forecast.rows(4242, start_day, 84)
	for row in rows:
		if bool(row.rare_fish) != bool(FarmWeather.effects(str(row.weather), "day").rare_fish):
			agree = false
	check("forecast rare fish agrees source", agree)
	var farm_text := FileAccess.get_file_as_string("res://game/farm.gd")
	check("adapter consumes effects rare fish",
		farm_text.contains("pond.rare_fish = bool(FarmWeather.effects(weather, phase).rare_fish)"))
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

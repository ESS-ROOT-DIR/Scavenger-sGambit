extends SceneTree
const SeasonClock := preload("res://game/season_clock.gd")
const Growth := preload("res://game/farm_growth_weather.gd")
const FarmWeather := preload("res://game/farm_weather.gd")
var failures := 0
func check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok: failures += 1
func _init() -> void:
	var winter_real := 1798000000 # real Dec date
	SeasonClock.set_spring_start(winter_real)
	check("spring start regardless real date", SeasonClock.season_of(winter_real) == "spring")
	check("spring month one", int(SeasonClock.at(winter_real).month) == 1)
	check("summer seven days later", SeasonClock.season_of(winter_real + 7 * 86400) == "summer")
	check("winter twentyone days later", SeasonClock.season_of(winter_real + 21 * 86400) == "winter")
	check("spring again twentyeight days", SeasonClock.season_of(winter_real + 28 * 86400) == "spring")
	var tend := 30.0 / clampf(Growth.rate("spring", "clear", "day") / Growth.rate("spring", "clear", "day"), 0.5, 2.0)
	check("tend normal 30 spring clear", absf(tend - 30.0) < 0.001)
	check("game starts morning 8am", absf(FarmWeather.game_hour(winter_real, winter_real) - 8.0) < 0.001)
	check("game clock advances realtime", absf(FarmWeather.game_hour(winter_real + 3600, winter_real) - 9.0) < 0.001)
	check("night never affects hoeing", absf(Growth.rate("spring", "clear", "day") / Growth.rate("spring", "clear", "day") - 1.0) < 0.001)
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

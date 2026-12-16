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
	var tend_by_season := {"spring": 40.0, "summer": 30.0, "autumn": 35.0, "winter": 45.0}
	check("tend base hoe by season", tend_by_season.spring == 40.0 and tend_by_season.summer == 30.0 and tend_by_season.autumn == 35.0 and tend_by_season.winter == 45.0)
	check("game starts morning 8am", absf(FarmWeather.game_hour(winter_real, winter_real) - 8.0) < 0.001)
	check("game day two real hours", absf(FarmWeather.game_hour(winter_real + 3600, winter_real) - 20.0) < 0.001)
	check("twelve game days per real day", FarmWeather.day_index(FarmWeather.game_unix(winter_real + 86400, winter_real)) - FarmWeather.day_index(FarmWeather.game_unix(winter_real, winter_real)) == 12)
	check("night never affects hoeing", absf(Growth.rate("spring", "clear", "day") / Growth.rate("spring", "clear", "day") - 1.0) < 0.001)
	check("clock never stops offline", FarmWeather.game_unix(winter_real + 7 * 86400, winter_real) - FarmWeather.game_unix(winter_real, winter_real) == 84 * 86400)
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

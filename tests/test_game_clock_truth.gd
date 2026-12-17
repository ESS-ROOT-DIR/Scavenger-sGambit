extends SceneTree
## Game clock truth, standalone.
const FarmWeather := preload("res://game/farm_weather.gd")
const SeasonClock := preload("res://game/season_clock.gd")
const Ladder := preload("res://game/tend_ladder.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	# Arbitrary real start (winter real date) still spring 08:00.
	var real_start := 1798000000
	SeasonClock.set_spring_start(real_start)
	check("spring start 08:00", absf(FarmWeather.game_hour(real_start, real_start) - 8.0) < 0.01,
		FarmWeather.game_hour(real_start, real_start))
	check("spring at start", SeasonClock.season_of(real_start) == "spring")
	# 2 real hours = 1 game day.
	var later := real_start + 7200
	check("1 game day 2 real hours",
		FarmWeather.day_index(FarmWeather.game_unix(later, real_start))
		== FarmWeather.day_index(FarmWeather.game_unix(real_start, real_start)) + 1)
	check("same game hour next day", absf(FarmWeather.game_hour(later, real_start) - 8.0) < 0.01)
	# Season 84 game days = 7 real days.
	var week_later := real_start + 7 * 86400
	check("season rolls after 7 real days", SeasonClock.season_of(week_later) == "summer")
	check("still spring day 6 real", SeasonClock.season_of(real_start + 6 * 86400) == "spring")
	check("night never affects hoeing",
		Ladder.seconds("spring", "clear", 0, false) == 40.0)
	# Real-date positive control: different real start, same spring.
	SeasonClock.set_spring_start(1700000000)
	check("real date control still spring 08:00",
		SeasonClock.season_of(1700000000) == "spring"
		and absf(FarmWeather.game_hour(1700000000, 1700000000) - 8.0) < 0.01)
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

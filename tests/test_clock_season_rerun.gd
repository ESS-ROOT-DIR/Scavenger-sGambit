extends SceneTree
## Game clock season rerun truth, standalone.
const FarmWeather := preload("res://game/farm_weather.gd")
const SeasonClock := preload("res://game/season_clock.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	var start := 1798000000
	SeasonClock.set_spring_start(start)
	var start_day := FarmWeather.spring_start_day()
	check("spring start 08:00", absf(FarmWeather.game_hour(start, start) - 8.0) < 0.01)
	check("1 game day 2 real hours",
		FarmWeather.day_index(FarmWeather.game_unix(start + 7200, start)) == start_day + 1)
	check("day83 spring", FarmWeather.season_of_day(start_day + 83) == "spring")
	check("day84 summer", FarmWeather.season_of_day(start_day + 84) == "summer")
	check("day252 winter", FarmWeather.season_of_day(start_day + 252) == "winter")
	check("day336 spring again", FarmWeather.season_of_day(start_day + 336) == "spring")
	var farm_text := FileAccess.get_file_as_string("res://game/farm_status.gd")
	check("calendar phase icons wired",
		farm_text.contains("🌅") and farm_text.contains("☀") and farm_text.contains("🌙"))
	# Real-date-driven control must fail: different real start, same spring.
	var first_spring := SeasonClock.season_of(start)
	SeasonClock.set_spring_start(1700000000)
	check("real date driven fails same spring",
		SeasonClock.season_of(1700000000) == "spring"
		and first_spring == "spring")
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

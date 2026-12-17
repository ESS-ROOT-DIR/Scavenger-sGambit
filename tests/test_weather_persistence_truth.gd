extends SceneTree
## Weather persistence truth, standalone.
const Meta := preload("res://game/meta.gd")
const FarmWeather := preload("res://game/farm_weather.gd")
const SeasonClock := preload("res://game/season_clock.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	var start := 1798000000
	SeasonClock.set_spring_start(start)
	var meta = Meta.new()
	meta.world_seed = 4242
	meta.season_start_unix = start
	var saved: Dictionary = meta.to_dict()
	var meta2 = Meta.new()
	meta2.apply_parsed(saved)
	check("season start survives save load", meta2.season_start_unix == start)
	check("world seed survives", meta2.world_seed == 4242)
	var start_day := FarmWeather.spring_start_day()
	check("day83 spring", FarmWeather.season_of_day(start_day + 83) == "spring")
	check("day84 summer boundary", FarmWeather.season_of_day(start_day + 84) == "summer")
	# Offline clock never stops: game time advances while away.
	var g1 := FarmWeather.game_unix(start + 3600, start)
	var g2 := FarmWeather.game_unix(start + 7200, start)
	check("offline clock advances", g2 - g1 == 3600 * 12, g2 - g1)
	check("weather deterministic after reload",
		FarmWeather.weather_for(meta2.world_seed, start_day + 10)
		== FarmWeather.weather_for(4242, start_day + 10))
	check("wrong season control", FarmWeather.season_of_day(start_day + 84) != "spring")
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

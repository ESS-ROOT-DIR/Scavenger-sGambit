extends SceneTree
## Weather bias shifts by season truth, standalone.
const FarmWeather := preload("res://game/farm_weather.gd")
const SeasonClock := preload("res://game/season_clock.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _count(seed_value: int, start: int, kind: String) -> int:
	var n := 0
	for d in 84 * 4:
		if FarmWeather.weather_for(seed_value, start + d % 84) == kind:
			n += 1
	return n
func _init() -> void:
	SeasonClock.set_spring_start(1798000000)
	var start := FarmWeather.spring_start_day()
	var spring_rain := _count(4242, start, "rain")
	var summer_rain := _count(4242, start + 84, "rain")
	var winter_storm := _count(4242, start + 252, "storm")
	var spring_storm := _count(4242, start, "storm")
	check("spring rainier than summer", spring_rain > summer_rain, [spring_rain, summer_rain])
	check("winter stormier than spring", winter_storm > spring_storm, [winter_storm, spring_storm])
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

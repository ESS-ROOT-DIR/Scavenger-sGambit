extends SceneTree
## Rain auto-water + shower overlap truth, standalone.
const FarmWeather := preload("res://game/farm_weather.gd")
const PlotStages := preload("res://game/plot_stage_visuals.gd")
const SeasonClock := preload("res://game/season_clock.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	SeasonClock.set_spring_start(1798000000)
	var start_day := FarmWeather.spring_start_day()
	var rain_day := -1
	var dry_day := -1
	for d in 84:
		var w := FarmWeather.weather_for(4242, start_day + d)
		if w == "rain" and rain_day < 0: rain_day = start_day + d
		if w == "clear" and dry_day < 0: dry_day = start_day + d
	check("rain auto water effect", bool(FarmWeather.effects("rain", "day").auto_water))
	check("dry day no auto water", not bool(FarmWeather.effects("clear", "day").auto_water))
	var win := FarmWeather.rain_window(4242, rain_day)
	check("planting during shower raining",
		FarmWeather.is_raining_at(4242, (int(win.start_unix) + int(win.end_unix)) / 2))
	check("dry day never raining",
		not FarmWeather.is_raining_at(4242, dry_day * FarmWeather.DAY_SEC + 43200))
	var hours := FarmWeather.rain_hours_between(4242, int(win.start_unix), int(win.end_unix))
	check("overlap bonus 1.25 per hour",
		absf(minf(hours * PlotStages.RAIN_CUT_PER_HOUR, PlotStages.RAIN_CUT_CAP)
		- minf(float(win.duration_hours) * 0.0125, 0.2)) < 0.0001)
	var season_hours := FarmWeather.rain_hours_between(4242,
		start_day * FarmWeather.DAY_SEC, (start_day + 84) * FarmWeather.DAY_SEC)
	check("hard cap 20", minf(season_hours * PlotStages.RAIN_CUT_PER_HOUR, PlotStages.RAIN_CUT_CAP) == 0.2)
	var farm_text := FileAccess.get_file_as_string("res://game/farm.gd")
	check("seeded auto water wired", farm_text.contains('str(plot.state) == "seeded" and FarmWeather.rain_hours_between'))
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

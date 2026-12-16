extends SceneTree
## Offline rain-overlap credit truth, standalone.
const FarmWeather := preload("res://game/farm_weather.gd")
const SeasonClock := preload("res://game/season_clock.gd")
const PlotStages := preload("res://game/plot_stage_visuals.gd")
const Growth := preload("res://game/farm_growth_weather.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	SeasonClock.set_spring_start(1798000000)
	var start_day := FarmWeather.spring_start_day()
	# Find a live rain day and its shower window.
	var rain_day := -1
	for d in 84:
		if FarmWeather.weather_for(4242, start_day + d) == "rain":
			rain_day = start_day + d
			break
	var w := FarmWeather.rain_window(4242, rain_day)
	check("rain shower window exists", rain_day > 0 and not w.is_empty())
	# Full overlap credits duration * 1.25%.
	var hours := FarmWeather.rain_hours_between(4242, int(w.start_unix), int(w.end_unix))
	var credit := minf(hours * PlotStages.RAIN_CUT_PER_HOUR, PlotStages.RAIN_CUT_CAP)
	check("full overlap credit 1.25pct per game hour",
		absf(credit - minf(float(w.duration_hours) * 0.0125, 0.2)) < 0.0001, credit)
	# Half overlap credits half.
	var mid := (int(w.start_unix) + int(w.end_unix)) / 2
	var half_hours := FarmWeather.rain_hours_between(4242, int(w.start_unix), mid)
	check("half overlap half credit", absf(half_hours - hours / 2.0) < 0.51, half_hours)
	# No overlap positive control credits zero.
	var after := FarmWeather.rain_hours_between(4242, int(w.end_unix), int(w.end_unix) + 3600)
	check("no overlap credits zero", after == 0.0, after)
	# Cap: a season of rain never exceeds 20 total.
	var season_hours := FarmWeather.rain_hours_between(4242,
		start_day * FarmWeather.DAY_SEC, (start_day + 84) * FarmWeather.DAY_SEC)
	check("season rain credit capped 20",
		minf(season_hours * PlotStages.RAIN_CUT_PER_HOUR, PlotStages.RAIN_CUT_CAP) == PlotStages.RAIN_CUT_CAP)
	check("night never affects hoeing",
		Growth.weather_mult("rain") == float(FarmWeather.effects("rain", "night").growth_mult))
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

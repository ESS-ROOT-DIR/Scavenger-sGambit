extends SceneTree
## Offline growth across weather/season boundary, standalone.
## Run: godot --headless -s tests/test_offline_weather_truth.gd

const FarmRules := preload("res://game/farm_rules.gd")
const FarmWeather := preload("res://game/farm_weather.gd")
const SeasonClock := preload("res://game/season_clock.gd")
const PlotStages := preload("res://game/plot_stage_visuals.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# 8h offline cap actually caps.
	var week_off := FarmRules.tick(7 * 86400, 0 + 1, 0, FarmRules.BASE_CAP_SEC)
	var eight_h := FarmRules.tick(8 * 3600 + 1, 1, 0, FarmRules.BASE_CAP_SEC)
	check("offline cap 8h caps a week absence",
		week_off[0] == eight_h[0] and int(week_off[0]) == 8, week_off)
	var under := FarmRules.tick(3 * 3600 + 1, 1, 0, FarmRules.BASE_CAP_SEC)
	check("under cap grows normally", int(under[0]) == 3, under)
	check("first launch no offline growth", FarmRules.tick(999999, 0, 0, FarmRules.BASE_CAP_SEC)[0] == 0)

	SeasonClock.set_spring_start(1798000000)
	var start_day := FarmWeather.spring_start_day()
	# Offline window crossing spring into summer, in game time.
	var from_unix := (start_day + 80) * FarmWeather.DAY_SEC
	var to_unix := (start_day + 90) * FarmWeather.DAY_SEC
	var rain_hours := FarmWeather.rain_hours_between(4242, from_unix, to_unix)
	# Live recompute: sum each day's rain window overlap by hand.
	var manual := 0.0
	for d in range(start_day + 80, start_day + 90):
		var w := FarmWeather.rain_window(4242, d)
		if not w.is_empty():
			manual += float(int(w.duration_hours))
	check("offline rain credit matches live rain math",
		absf(rain_hours - manual) < 0.001, [rain_hours, manual])
	var bonus := minf(rain_hours * PlotStages.RAIN_CUT_PER_HOUR,
		PlotStages.RAIN_CUT_CAP)
	check("offline rain bonus capped 20pct", bonus <= 0.2 + 0.0001, bonus)
	# Storm days grant no rain credit offline.
	var storm_ok := true
	var storm_seen := 0
	for d in range(start_day, start_day + 168):
		if FarmWeather.weather_for(4242, d) == "storm":
			storm_seen += 1
			if FarmWeather.rain_hours_between(4242,
					d * FarmWeather.DAY_SEC,
					(d + 1) * FarmWeather.DAY_SEC) != 0.0:
				storm_ok = false
	check("storm days no offline rain credit", storm_ok and storm_seen > 0, storm_seen)
	# Season rollover during absence lands correctly.
	check("season before absence spring",
		FarmWeather.season_of_day(start_day + 80) == "spring")
	check("season after absence summer",
		FarmWeather.season_of_day(start_day + 90) == "summer")
	check("month rolls with season",
		FarmWeather.month_name_of_day(start_day + 90) != FarmWeather.month_name_of_day(start_day + 80))
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

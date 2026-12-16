extends SceneTree
## Storm + offline weather truth combined, standalone.
## Run: godot --headless -s tests/test_storm_offline_truth.gd

const FarmWeather := preload("res://game/farm_weather.gd")
const SeasonClock := preload("res://game/season_clock.gd")
const PlotStages := preload("res://game/plot_stage_visuals.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

## Mirror of farm entry credit: bonus from rain hours since
## credited_unix, capped; returns [new_bonus, new_credited].
func _credit(bonus: float, credited: int, from_unix: int, to_unix: int) -> Array:
	var start := maxi(from_unix, credited)
	var hours := FarmWeather.rain_hours_between(4242, start, to_unix)
	return [minf(bonus + hours * PlotStages.RAIN_CUT_PER_HOUR,
		PlotStages.RAIN_CUT_CAP), to_unix]

func _init() -> void:
	SeasonClock.set_spring_start(1798000000)
	var start_day := FarmWeather.spring_start_day()
	# Rare fish window: storm day phase, night any weather.
	check("storm day rare fish", bool(FarmWeather.effects("storm", "day").rare_fish))
	check("clear day no rare fish", not bool(FarmWeather.effects("clear", "day").rare_fish))
	check("rain day no rare fish", not bool(FarmWeather.effects("rain", "day").rare_fish))
	check("night rare fish any weather", bool(FarmWeather.effects("clear", "night").rare_fish))
	# Offline window with rain, split at save/load boundary.
	var from_unix := start_day * FarmWeather.DAY_SEC
	var mid_unix := (start_day + 5) * FarmWeather.DAY_SEC
	var to_unix := (start_day + 12) * FarmWeather.DAY_SEC
	var whole := _credit(0.0, 0, from_unix, to_unix)
	var first := _credit(0.0, 0, from_unix, mid_unix)
	var second := _credit(float(first[0]), int(first[1]), from_unix, to_unix)
	check("split credit equals whole credit",
		absf(float(second[0]) - float(whole[0])) < 0.0001,
		[second[0], whole[0]])
	# Second load at same instant adds zero, positive control.
	var reload := _credit(float(second[0]), int(second[1]), from_unix, to_unix)
	check("second load adds zero", absf(float(reload[0]) - float(second[0])) < 0.000001)
	# Storm days inside window contribute zero rain hours.
	var storm_hours := 0.0
	var storm_seen := 0
	for d in range(start_day, start_day + 168):
		if FarmWeather.weather_for(4242, d) == "storm":
			storm_seen += 1
			storm_hours += FarmWeather.rain_hours_between(4242,
				d * FarmWeather.DAY_SEC, (d + 1) * FarmWeather.DAY_SEC)
	check("storm never double credits rain", storm_hours == 0.0 and storm_seen > 0, storm_seen)
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

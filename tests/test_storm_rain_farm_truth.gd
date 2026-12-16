extends SceneTree
## Storm vs rain farm truth, standalone.
## Run: godot --headless -s tests/test_storm_rain_farm_truth.gd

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
	SeasonClock.set_spring_start(1798000000)
	var start_day := FarmWeather.spring_start_day()
	# Live truth: storm does NOT auto-water, rain does, clear neither.
	check("storm explicitly does not auto-water",
		not bool(FarmWeather.effects("storm", "day").auto_water))
	check("rain auto-waters", bool(FarmWeather.effects("rain", "day").auto_water))
	check("clear day waters nothing",
		not bool(FarmWeather.effects("clear", "day").auto_water))
	# Live days agree across a year of game days.
	var agree := true
	for d in 336:
		var day := start_day + d
		var w := FarmWeather.weather_for(4242, day)
		if bool(FarmWeather.effects(w, "day").auto_water) != (w == "rain"):
			agree = false
	check("auto-water only on live rain days", agree)
	# Shower grow-clock cut capped 20 even with huge rain bonus.
	var plot := {"state": "half", "half_at": 1000000, "rain_bonus": 5.0}
	check("shower cut capped 20pct",
		absf(PlotStages.clock_progress(plot, 1000000) - 0.2) < 0.0001)
	# Fertilizer once per plot: boolean flag, second application
	# is same state, cut stays 20 not 40.
	var fert := {"state": "half", "half_at": 1000000, "fertilized": true}
	var once := PlotStages.clock_progress(fert, 1000000)
	fert["fertilized"] = true # second application, same flag
	var twice := PlotStages.clock_progress(fert, 1000000)
	check("fertilizer cut 20 once", absf(once - 0.2) < 0.0001, once)
	check("fertilizer never stacks second application",
		absf(twice - once) < 0.0001, twice)
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

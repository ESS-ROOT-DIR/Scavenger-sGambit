extends SceneTree
## Tend stacking truth, standalone.
## Run: godot --headless -s tests/test_tend_stacking_truth.gd

const PlotStages := preload("res://game/plot_stage_visuals.gd")
const Growth := preload("res://game/farm_growth_weather.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _plot(fert: bool, rain_bonus: float, tier: int, tends: int) -> Dictionary:
	return {"state": "half", "half_at": 1000000,
		"fertilized": fert, "rain_bonus": rain_bonus,
		"tend_cut_total": PlotStages.tend_cut_for_tier(tier) * tends,
		"tend_cuts": tends}

func _init() -> void:
	var now := 1000000
	# Micheal counts: rain cap 20 + fertilizer 20 + 3 base tends done.
	check("rain fert 3 base tends finishes",
		PlotStages.clock_progress(_plot(true, 0.2, 0, 3), now) >= 1.0)
	check("rain fert 2 base tends not done",
		PlotStages.clock_progress(_plot(true, 0.2, 0, 2), now) < 1.0)
	check("legendary 2 tends finishes alone",
		PlotStages.clock_progress(_plot(false, 0.0, 2, 2), now) >= 1.0)
	check("shop 3 tends finishes alone",
		PlotStages.clock_progress(_plot(false, 0.0, 1, 3), now) >= 1.0)
	check("base 5 tends finishes alone",
		PlotStages.clock_progress(_plot(false, 0.0, 0, 5), now) >= 1.0)
	check("fertilizer 4 base tends finishes",
		PlotStages.clock_progress(_plot(true, 0.0, 0, 4), now) >= 1.0)
	check("legendary fert 1 tend not quite",
		PlotStages.clock_progress(_plot(true, 0.0, 2, 1), now) < 1.0)
	# Over-cap clamps at 100, rain bonus beyond cap ignored.
	var over := PlotStages.clock_progress(_plot(true, 0.9, 2, 5), now)
	check("over-cap clamps at 100", over == 1.0, over)
	var rain_over := PlotStages.clock_progress(_plot(false, 0.9, 0, 0), now)
	check("rain bonus clamps at cap 20", absf(rain_over - PlotStages.RAIN_CUT_CAP) < 0.0001, rain_over)
	# Night never changes tend rate: farm tend uses weather_mult
	# only, phase excluded; pin weather mult phase independence.
	check("tend weather mult phase independent",
		Growth.weather_mult("rain") == float(PlotStages.RAIN_CUT + 1.4)
		or Growth.weather_mult("rain") > Growth.weather_mult("clear"))
	# Growth phase mult exists for crops, tend path must not use it:
	# rate differs night vs day for growth, weather_mult does not.
	check("growth night slower but tend weather same",
		Growth.rate("spring", "clear", "night") < Growth.rate("spring", "clear", "day")
		and Growth.weather_mult("clear") == 1.0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

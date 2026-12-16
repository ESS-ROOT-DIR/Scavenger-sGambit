extends SceneTree
const PlotStages := preload("res://game/plot_stage_visuals.gd")
const FarmWeather := preload("res://game/farm_weather.gd")
var failures := 0
func check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok: failures += 1
func _init() -> void:
	var now := 2000000000
	var base := {"state": "half", "half_at": now, "tend_cuts": 0, "rain_cuts": 0}
	check("rain no cuts no progress", PlotStages.clock_progress(base, now) == 0.0)
	var one := base.duplicate(); one.rain_cuts = 1
	check("rain one day cuts 10pct", absf(PlotStages.clock_progress(one, now) - 0.1) < 0.001)
	var many := base.duplicate(); many.rain_cuts = 20
	check("rain capped at 20pct", absf(PlotStages.clock_progress(many, now) - 0.2) < 0.001)
	var both := base.duplicate(); both.rain_cuts = 5; both.tend_cuts = 2
	check("rain plus tend stacks", absf(PlotStages.clock_progress(both, now) - 0.6) < 0.001)
	var rain_day := -1
	for d in range(20000, 20100):
		if FarmWeather.weather_for(4242, d) == "rain":
			rain_day = d
			break
	var w := FarmWeather.rain_window(4242, rain_day)
	check("rain window 3-10h", rain_day > 0 and int(w.duration_hours) >= 3 and int(w.duration_hours) <= 10)
	check("rain hours overlap exact", absf(FarmWeather.rain_hours_between(4242, int(w.start_unix), int(w.end_unix)) - float(w.duration_hours)) < 0.01)
	check("rain not raining outside window", not FarmWeather.is_raining_at(4242, int(w.end_unix) + 3600) or FarmWeather.weather_for(4242, rain_day + 1) == "rain")
	var week_hours := FarmWeather.rain_hours_between(4242, rain_day * 86400, (rain_day + 7) * 86400)
	check("rain week is hours not lump", week_hours >= float(w.duration_hours) and week_hours < 70.0)
	var fert := base.duplicate(); fert.fertilized = true; fert.tend_cuts = 4
	check("fertilizer plus four tends finishes", PlotStages.clock_progress(fert, now) >= 1.0)
	var fert_only := base.duplicate(); fert_only.fertilized = true
	check("fertilizer alone cuts 20pct", absf(PlotStages.clock_progress(fert_only, now) - 0.2) < 0.001)
	check("shop tend cut three finish", PlotStages.tend_cut_for_tier(1) * 3.0 >= 1.0)
	check("legendary tend cut two finish", PlotStages.tend_cut_for_tier(2) * 2.0 >= 1.0)
	var shop := base.duplicate(); shop.tend_cut_total = PlotStages.tend_cut_for_tier(1) * 3.0
	check("shop three tends clock full", PlotStages.clock_progress(shop, now) >= 1.0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

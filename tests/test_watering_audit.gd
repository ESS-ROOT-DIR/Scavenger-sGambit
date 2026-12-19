extends SceneTree
## Watering interactions audit: rain, ad boost tiers,
## walk-away interrupt, tab-out wall clock. Positive controls.
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _init() -> void:
	var FW = load("res://game/farm_weather.gd")
	# Ad boost -2s every tier, legendary floor.
	var meta = load("res://game/meta.gd").new()
	meta.ad_boost_until = int(Time.get_unix_time_from_system()) + 600
	var expect := [8.0, 6.0, 0.5]
	for tier in 3:
		meta.can_tier = tier
		check(meta.water_seconds() == expect[tier],
			"ad boost tier %d watering %ss" % [tier, expect[tier]])
	meta.ad_boost_until = 0
	meta.can_tier = 0
	check(meta.water_seconds() == 10.0, "positive control no boost base 10s")

	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	# Rain auto-water: find a seeded rain day, seeded plot
	# advances free, can charge untouched.
	var rain_day := -1
	for d in 120:
		if FW.rain_hours_between(777, d * FW.DAY_SEC,
				(d + 1) * FW.DAY_SEC - 1) > 0.0:
			rain_day = d
			break
	check(rain_day >= 0, "positive control rain day exists seed 777")
	farm.meta.world_seed = 777
	farm.farm_day = rain_day
	farm.meta.water_can = 2
	farm.meta.farm_plots[0] = {"state": "seeded", "seed_kind": "herb"}
	# Deterministic clock: invert game_unix so game_now lands
	# at the end of the seeded rain day, shower fully inside
	# the window whatever the wall clock says. PASS count is
	# exact-gated, so no check may depend on run time.
	var start_unix: int = farm.meta.season_start_unix
	var game_target: int = (rain_day + 1) * FW.DAY_SEC
	var real_now: int = start_unix + int(round(float(
		game_target - (FW.day_index(start_unix) * FW.DAY_SEC
			+ FW.GAME_MORNING_HOUR * 3600))
		/ float(FW.GAME_TIME_SCALE)))
	check(FW.rain_hours_between(777, rain_day * FW.DAY_SEC,
		FW.game_unix(real_now, start_unix)) > 0.0,
		"positive control injected clock inside rain window")
	# All plots (Micheal 2026-12-19): every seeded
	# plot waters, every half plot earns rain bonus,
	# empty stays empty.
	while farm.meta.farm_plots.size() < 6:
		farm.meta.farm_plots.append({"state": "empty"})
	farm.meta.farm_plots[1] = {"state": "seeded", "seed_kind": "herb"}
	farm.meta.farm_plots[2] = {"state": "half", "seed_kind": "herb",
		"half_at": real_now - 86400, "rain_bonus": 0.0}
	farm.meta.farm_plots[3] = {"state": "half", "seed_kind": "herb",
		"half_at": real_now - 86400, "rain_bonus": 0.0}
	farm.meta.farm_plots[4] = {"state": "watered", "seed_kind": "herb"}
	farm.meta.farm_plots[5] = {"state": "empty"}
	farm._apply_weather_to_plots(real_now)
	check(str(farm.meta.farm_plots[0].state) == "watered",
		"rain advances seeded to watered")
	check(str(farm.meta.farm_plots[1].state) == "watered",
		"rain waters every seeded plot")
	check(float(farm.meta.farm_plots[2].get("rain_bonus", 0.0)) > 0.0
		and float(farm.meta.farm_plots[3].get("rain_bonus", 0.0)) > 0.0,
		"rain bonus every half plot")
	check(str(farm.meta.farm_plots[5].state) == "empty",
		"rain leaves empty plot empty")
	check(farm.meta.water_can == 2, "rain spends no can charge")
	# Walk-away: charge spent at start, stage not advanced.
	# Start is one owned plot (START_PLOTS): reuse plot 0.
	farm.meta.ad_boost_until = 0
	farm.meta.can_tier = 0
	farm.meta.water_can = 3
	farm.meta.farm_plots[0] = {"state": "seeded", "seed_kind": "herb"}
	farm.player.position = farm.plot_pos[0] + Vector3(0.5, 0, 0)
	farm._on_button("Action")
	check(farm.water_plot == 0, "dry Action starts timed watering")
	check(farm.meta.water_can == 2, "watering spends one can charge at start")
	farm.player.position += Vector3(10, 0, 0)
	farm._update_water(0.016)
	check(farm.water_plot == -1, "walk-away interrupts watering")
	check(str(farm.meta.farm_plots[0].state) == "seeded",
		"walk-away stage stays seeded")
	check(farm.meta.water_can == 2, "walk-away charge stays spent")
	# Tab-out wall clock completes.
	farm.player.position = farm.plot_pos[0] + Vector3(0.5, 0, 0)
	farm._on_button("Action")
	farm.water_start_unix = Time.get_unix_time_from_system() - 11.0
	farm._update_water(0.016)
	check(str(farm.meta.farm_plots[0].state) == "watered",
		"tab-out 11s wall clock completes 10s watering")
	print("failures: ", failures)
	quit(1 if failures else 0)

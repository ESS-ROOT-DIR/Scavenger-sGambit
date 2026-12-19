extends SceneTree
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _init() -> void:
	var meta = load("res://game/meta.gd").new()
	meta.can_tier = 0
	check(meta.water_seconds() == 10.0 and meta.water_can_capacity() == 3, "base can 10s capacity 3")
	meta.can_tier = 1
	check(meta.water_seconds() == 8.0 and meta.water_can_capacity() == 9, "shop can 8s capacity 9")
	meta.can_tier = 2
	check(meta.water_seconds() == 2.0 and meta.water_can_capacity() == 36, "legendary gift can 2s capacity 36")
	meta.can_tier = 0
	meta.ad_boost_until = int(Time.get_unix_time_from_system()) + 600
	check(meta.water_seconds() == 8.0, "ad boost base watering 10-2=8s")
	meta.can_tier = 2
	check(meta.water_seconds() == 0.5, "ad boost legendary floored 0.5s")
	meta.ad_boost_until = 0
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	farm.meta.can_tier = 0
	farm.meta.farm_plots[0] = {"state": "seeded", "seed_kind": "herb"}
	farm._start_water(0)
	check(farm.water_plot == 0 and farm.hud_hoe.visible, "watering bar shows like tending")
	farm.water_start_unix = Time.get_unix_time_from_system() - 11.0
	farm._update_water(0.016)
	check(str(farm.meta.farm_plots[0].state) == "watered", "bar complete advances seeded to watered")
	# Watering step exists dry (Micheal 2026-12-19: watering
	# disappeared). Planting dry lands seeded, label WATER,
	# Action starts can watering and spends one charge.
	farm.meta.has_sprinkler = false
	farm.weather = "clear"
	# Force dry deterministically: season start now puts game
	# clock at 08:00 today; pick a seed with no shower then.
	var FW0 = load("res://game/farm_weather.gd")
	var now0 := int(Time.get_unix_time_from_system())
	farm.meta.season_start_unix = now0
	for s in range(1, 8000):
		if not FW0.is_raining_at(s,
				FW0.day_index(now0) * FW0.DAY_SEC + 8 * 3600):
			farm.meta.world_seed = s
			break
	farm.meta.seed_stock["herb"] = 5
	farm.meta.farm_plots[0] = {"state": "empty", "seed_kind": "herb"}
	farm.player.position = farm.plot_pos[0] + Vector3(0.5, 0, 0)
	farm._on_button("Action")
	check(str(farm.meta.farm_plots[0].state) == "seeded",
		"dry planting lands seeded not watered")
	check(farm._action_label() == "WATER", "seeded label WATER reachable")
	farm.meta.water_can = 0
	farm._on_button("Action")
	check(farm.water_plot < 0
		and str(farm.meta.farm_plots[0].state) == "seeded",
		"empty can refuses watering, stays seeded")
	farm.meta.water_can = 2
	farm._on_button("Action")
	check(farm.water_plot == 0 and farm.meta.water_can == 1,
		"Action waters with can, spends one charge")
	farm.water_plot = -1
	# Rain positive control: planting inside an actual shower
	# auto-waters, no can spent.
	var FW = load("res://game/farm_weather.gd")
	var now := int(Time.get_unix_time_from_system())
	var rain_seed := -1
	for s in range(1, 8000):
		if FW.weather_for(s, FW.day_index(now)) == "rain" \
				and FW.is_raining_at(s,
					FW.day_index(now) * FW.DAY_SEC + 8 * 3600):
			rain_seed = s
			break
	check(rain_seed > 0, "rain shower seed found for control")
	if rain_seed > 0:
		farm.meta.world_seed = rain_seed
		farm.meta.season_start_unix = now
		farm.weather = "rain"
		farm.meta.water_can = 1
		farm.meta.farm_plots[0] = {"state": "empty", "seed_kind": "herb"}
		farm.player.position = farm.plot_pos[0] + Vector3(0.5, 0, 0)
		farm._on_button("Action")
		check(str(farm.meta.farm_plots[0].state) == "watered"
			and farm.meta.water_can == 1,
			"planting in shower rain-waters, can untouched")
	print("failures: ", failures)
	quit(1 if failures else 0)

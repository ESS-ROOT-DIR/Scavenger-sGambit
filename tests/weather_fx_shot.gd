extends SceneTree
## Weather fx eyes-on panels: lite rain, storm rain, winter
## snow clumps, heat lightning night. Montaged outside.
## xvfb-run godot --resolution 1280x720 -s tests/weather_fx_shot.gd
const FarmWeather := preload("res://game/farm_weather.gd")
func _snap(farm: Node, path: String, frames: int = 25) -> void:
	for i in frames:
		await process_frame
		farm._sky_fx(0.016)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("SHOT ", path)
func _init() -> void:
	var farm: Node = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	# Calendar tick in _process would reset farm_day to today;
	# freeze it and tick sky fx by hand for each panel.
	farm.set_process(false)
	farm.farm_day = FarmWeather.spring_start_day()
	farm.phase = "day"
	farm.weather = "rain"
	await _snap(farm, "/tmp/weather_lite.png")
	farm.weather = "storm"
	await _snap(farm, "/tmp/weather_storm.png")
	farm.farm_day = FarmWeather.spring_start_day() + 252
	farm._season_fx_kind = ""
	farm._apply_season_visuals()
	await _snap(farm, "/tmp/weather_snow.png", 70)
	farm.farm_day = FarmWeather.spring_start_day()
	farm._season_fx_kind = ""
	farm._apply_season_visuals()
	farm.weather = "clear"
	farm.weather_tomorrow = "storm"
	farm.phase = "night"
	farm._lightning_next = 0.0
	farm._sky_fx(0.001)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/weather_heat.png")
	print("SHOT /tmp/weather_heat.png flash ", farm._lightning_flash)
	quit(0)

extends SceneTree
## Night darkness rain lightning truth, standalone.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	var scene: PackedScene = load("res://game/farm.tscn")
	var farm = scene.instantiate()
	# Spring day: winter precip is snow, not rain streaks.
	farm.farm_day = load("res://game/farm_weather.gd").spring_start_day()
	farm.phase = "night"
	farm.weather = "rain"
	farm._build_sky(1.0)
	check("night ambient low", farm._env_res.ambient_light_energy <= 0.15,
		farm._env_res.ambient_light_energy)
	check("rain particles emitting", farm._rain_fx.emitting and farm._rain_fx.amount >= 500)
	farm.weather = "clear"
	farm._sky_fx(0.016)
	check("clear stops rain", not farm._rain_fx.emitting)
	farm.weather = "storm"
	farm._lightning_next = 0.0
	farm._sky_fx(0.016)
	check("lightning flash bright", farm._env_res.ambient_light_energy > 1.0,
		farm._env_res.ambient_light_energy)
	var flash_energy: float = farm._env_res.ambient_light_energy
	farm._sky_fx(0.1)
	check("lightning decays", farm._env_res.ambient_light_energy < flash_energy)
	farm._sky_hour = 12.0
	farm._lightning_flash = 0.0
	farm._sky_fx(0.016)
	check("day ambient brighter than night", farm._env_res.ambient_light_energy > 0.15)
	farm.free()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

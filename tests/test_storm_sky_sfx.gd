extends SceneTree
## Storm sky clouds sfx truth, standalone.
const FarmWeather := preload("res://game/farm_weather.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	var storm_night := FarmWeather.sky_color("storm", "night")
	var clear_night := FarmWeather.sky_color("clear", "night")
	check("storm night sky darker", storm_night.r < clear_night.r and storm_night.b < clear_night.b,
		[storm_night, clear_night])
	check("storm day darker than rain day",
		FarmWeather.sky_color("storm", "day").r < FarmWeather.sky_color("rain", "day").r)
	var scene: PackedScene = load("res://game/farm.tscn")
	var farm = scene.instantiate()
	farm.weather = "storm"
	farm.phase = "night"
	farm._build_sky(1.0)
	check("clouds emitting storm", farm._cloud_fx.emitting)
	# Loop is two voices overlapping 0.3s, stream loop off.
	check("rain sfx SG_Rain two voices overlap loop",
		farm._rain_sfx.stream != null
		and not farm._rain_sfx.stream.loop
		and farm._rain_sfx_b.stream == farm._rain_sfx.stream
		and farm._rain_loop_len > 0.3)
	check("thunder sfx SG_Lightning loaded", farm._thunder_sfx.stream != null)
	farm.weather = "clear"
	farm._sky_fx(0.016)
	check("clouds off clear", not farm._cloud_fx.emitting)
	farm.free()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

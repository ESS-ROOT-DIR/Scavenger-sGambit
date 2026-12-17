extends SceneTree
## Seasonal visuals truth, standalone.
const Visuals := preload("res://game/farm_season_visuals.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	check("winter snow cover white", Visuals.ground_tint("winter", 40).r > 0.9)
	check("winter snow particles", str(Visuals.particles_for("winter").kind) == "snow"
		and int(Visuals.particles_for("winter").amount) >= 500)
	check("autumn leaves orange", str(Visuals.particles_for("autumn").kind) == "leaves"
		and Visuals.ground_tint("autumn", 10).r > Visuals.ground_tint("autumn", 10).g)
	check("spring brownish to green",
		Visuals.ground_tint("spring", 0).g < Visuals.ground_tint("spring", 83).g
		and Visuals.ground_tint("spring", 0).r > Visuals.ground_tint("spring", 83).r)
	check("summer lush green", Visuals.ground_tint("summer", 40).g > 0.9)
	check("sound hooks ready",
		Visuals.sound_id("rain", "spring") == "weather_rain_loop"
		and Visuals.sound_id("storm", "spring") == "weather_thunder"
		and Visuals.sound_id("clear", "winter") == "weather_snow_wind")
	var farm_text := FileAccess.get_file_as_string("res://game/farm.gd")
	check("farm wired season visuals", farm_text.contains("_apply_season_visuals()")
		and farm_text.contains("weather_sound_id"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

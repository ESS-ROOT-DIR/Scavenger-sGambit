extends SceneTree
## Rare fish wording vs source truth, standalone.
const FarmWeather := preload("res://game/farm_weather.gd")
const Forecast := preload("res://game/farm_forecast.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	check("storm wording true", bool(FarmWeather.effects("storm", "day").rare_fish)
		and Forecast.hint_for("storm", 0.5, 0.0).contains("rare fish"))
	check("clear day no rare promise source",
		not bool(FarmWeather.effects("clear", "day").rare_fish)
		and not Forecast.hint_for("clear", 1.0, 0.0).contains("rare fish"))
	var farm_text := FileAccess.get_file_as_string("res://game/farm.gd")
	var forecast_text := FileAccess.get_file_as_string("res://game/farm_forecast.gd")
	check("no storm-only promise in wording",
		not farm_text.contains("only storm") and not forecast_text.contains("only storm")
		and not farm_text.contains("storm only") and not forecast_text.contains("storm only"))
	# Gap: night opens rare fish but no announcement text names it.
	check("night source opens rare fish", bool(FarmWeather.effects("clear", "night").rare_fish))
	check("RED night rare fish announced",
		farm_text.contains("night") and farm_text.contains("rare fish bite at night"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

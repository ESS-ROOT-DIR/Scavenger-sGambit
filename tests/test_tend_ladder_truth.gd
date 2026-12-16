extends SceneTree
## Tend ladder truth, standalone.
const Ladder := preload("res://game/tend_ladder.gd")
const FarmWeather := preload("res://game/farm_weather.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	check("base spring40 summer30 autumn35 winter45",
		Ladder.base_seconds("spring", 0, false) == 40.0
		and Ladder.base_seconds("summer", 0, false) == 30.0
		and Ladder.base_seconds("autumn", 0, false) == 35.0
		and Ladder.base_seconds("winter", 0, false) == 45.0)
	check("shop flat minus10 all seasons",
		Ladder.base_seconds("spring", 1, false) == 30.0
		and Ladder.base_seconds("winter", 1, false) == 35.0)
	check("legendary minus50 seasonal base",
		Ladder.base_seconds("spring", 0, true) == 20.0
		and Ladder.base_seconds("summer", 0, true) == 15.0
		and Ladder.base_seconds("winter", 0, true) == 22.5)
	check("weather nudge after rain faster storm slower",
		Ladder.seconds("spring", "rain", 0, false) < 40.0
		and Ladder.seconds("spring", "storm", 0, false) > 40.0)
	check("night never affects hoeing",
		Ladder.seconds("spring", "rain", 0, false)
		== Ladder.base_seconds("spring", 0, false) / clampf(float(FarmWeather.effects("rain", "night").growth_mult), 0.75, 1.5))
	# Wrong-season positive control.
	check("wrong season differs",
		Ladder.base_seconds("winter", 0, false) != Ladder.base_seconds("spring", 0, false))
	# Drift guard: farm.gd table matches module.
	var farm_text := FileAccess.get_file_as_string("res://game/farm.gd")
	check("farm table matches ladder no drift",
		farm_text.contains('"spring": 40.0') and farm_text.contains('"winter": 45.0')
		and farm_text.contains("base -= 10.0") and farm_text.contains("base *= 0.5"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

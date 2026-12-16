extends SceneTree
## Tend end-to-end through farm tend_seconds, standalone.
const FarmWeather := preload("res://game/farm_weather.gd")
const SeasonClock := preload("res://game/season_clock.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	SeasonClock.set_spring_start(1798000000)
	var start_day := FarmWeather.spring_start_day()
	var scene: PackedScene = load("res://game/farm.tscn")
	var farm = scene.instantiate()
	# Do not add to tree: _ready must not run, tend_seconds only.
	farm.weather = "clear"
	farm.phase = "day"
	farm.meta.hoe_tier = 0
	farm.meta.has_epic_hoe = false
	var expected := {0: 40.0, 84: 30.0, 168: 35.0, 252: 45.0}
	var ok := true
	for offset in expected:
		farm.farm_day = start_day + int(offset)
		if absf(farm.tend_seconds() - float(expected[offset])) > 0.001:
			ok = false
	check("season base through farm tend_seconds", ok)
	farm.farm_day = start_day
	farm.meta.hoe_tier = 1
	check("shop hoe minus10 e2e", absf(farm.tend_seconds() - 30.0) < 0.001, farm.tend_seconds())
	farm.meta.hoe_tier = 0
	farm.meta.has_epic_hoe = true
	check("legendary minus50 e2e", absf(farm.tend_seconds() - 20.0) < 0.001, farm.tend_seconds())
	farm.meta.has_epic_hoe = false
	farm.weather = "rain"
	var rain_sec: float = farm.tend_seconds()
	farm.phase = "night"
	check("weather nudge rain faster", rain_sec < 40.0, rain_sec)
	check("night never affects hoeing e2e", absf(farm.tend_seconds() - rain_sec) < 0.001)
	farm.weather = "clear"
	farm.farm_day = start_day + 252
	check("wrong season control winter differs", absf(farm.tend_seconds() - 45.0) < 0.001)
	farm.free()
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

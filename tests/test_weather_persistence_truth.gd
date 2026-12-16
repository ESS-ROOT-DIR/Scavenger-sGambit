extends SceneTree
## Weather persistence truth, standalone.
## Run: godot --headless -s tests/test_weather_persistence_truth.gd

const FarmWeather := preload("res://game/farm_weather.gd")
const SeasonClock := preload("res://game/season_clock.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	SeasonClock.set_spring_start(1798000000)
	var start_day := FarmWeather.spring_start_day()
	# Save/load roundtrip: only seed+day persist, weather derived.
	var saved := JSON.stringify({"world_seed": 4242, "farm_day": start_day + 40})
	var loaded: Dictionary = JSON.parse_string(saved)
	var before := FarmWeather.weather_for(4242, start_day + 40)
	var after := FarmWeather.weather_for(int(loaded.world_seed), int(loaded.farm_day))
	check("current weather survives save load", before == after, [before, after])
	check("same seed day identical across loads",
		FarmWeather.weather_for(4242, start_day + 40) == before)
	# Day rollover rerolls from seed: some day in week differs.
	var differs := false
	for d in 14:
		if FarmWeather.weather_for(4242, start_day + 40 + d) != before:
			differs = true
	check("day rollover rerolls from seed", differs)
	# Every generated id is a known weather id.
	var ids_ok := true
	for d in 336:
		if FarmWeather.weather_for(4242, start_day + d) not in FarmWeather.WEATHER_ORDER:
			ids_ok = false
	check("generated ids always valid", ids_ok)
	# Corrupted id refused loud: valid flag false, not silent clear.
	var bad := FarmWeather.effects("hurricane", "day")
	check("corrupted weather id flagged invalid", not bool(bad.valid))
	check("valid weather flagged valid", bool(FarmWeather.effects("rain", "day").valid))
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

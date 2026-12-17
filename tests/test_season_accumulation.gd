extends SceneTree
## Season accumulation curves truth, standalone.
const Accum := preload("res://game/season_accumulation.gd")
const FarmWeather := preload("res://game/farm_weather.gd")
const SeasonClock := preload("res://game/season_clock.gd")
const Meta := preload("res://game/meta.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	SeasonClock.set_spring_start(1798000000)
	var winter_start := FarmWeather.spring_start_day() + 252
	# Snow stacks monotonic on snow days, melts gradual dry.
	var stack_ok := true
	var melt_ok := true
	for d in range(1, 84):
		var w := FarmWeather.weather_for(4242, winter_start + d)
		var before := Accum.snow_cover(4242, winter_start, d - 1)
		var after := Accum.snow_cover(4242, winter_start, d)
		if w in ["rain", "storm"] and after < before: stack_ok = false
		if w not in ["rain", "storm"] and before - after > 0.031: melt_ok = false
	check("snow stacks monotonic snow days", stack_ok)
	check("snow melts gradually", melt_ok)
	check("leaf sparse to everywhere",
		Accum.leaf_cover("autumn", 0) < 0.1 and Accum.leaf_cover("autumn", 83) >= 0.99)
	check("leaves brown by end", Accum.leaf_tint(83).r < Accum.leaf_tint(0).r)
	check("flowers none fall winter",
		Accum.flower_density("autumn", 40) == 0.0 and Accum.flower_density("winter", 40) == 0.0)
	check("flowers grow spring",
		Accum.flower_density("spring", 0) == 0.0
		and Accum.flower_density("spring", 83) > 0.7)
	check("overlap blend moves tint",
		Accum.blended_ground_tint("winter", 83) != Accum.blended_ground_tint("winter", 40))
	var meta = Meta.new()
	meta.season_accum = {"snow_cover": 0.54}
	var meta2 = Meta.new()
	meta2.apply_parsed(meta.to_dict())
	check("accumulation persists save load", absf(float(meta2.season_accum.snow_cover) - 0.54) < 0.001)
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

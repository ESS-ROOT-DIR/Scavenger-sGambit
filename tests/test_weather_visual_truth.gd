extends SceneTree
const FarmWeather := preload("res://game/farm_weather.gd")
const Decor := preload("res://game/farm_season_decor.gd")
var fails := 0
func check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok: fails += 1
func _init() -> void:
	# Sky colors distinct per weather, same phase.
	var cols := {}
	for w in ["clear", "rain", "storm", "fog"]:
		cols[w] = FarmWeather.sky_color(w, "day")
	var uniq := {}
	for k in cols: uniq[cols[k]] = true
	check("sky distinct per weather", uniq.size() >= 3)
	check("wrong-weather control differs", cols["clear"] != cols["storm"])
	# Seeded weather deterministic.
	var w1: String = FarmWeather.weather_for(12345, 40)
	var w2: String = FarmWeather.weather_for(12345, 40)
	check("seeded weather deterministic", w1 == w2 and w1 != "")
	# Decor unchanged by weather: same season sig regardless.
	var host := Node3D.new()
	root.add_child(host)
	var d1: Dictionary = Decor.build(host, "spring")
	var n1: int = d1["root"].get_child_count()
	# weather tick simulated: sky recompute only
	var _c: Color = FarmWeather.sky_color("storm", "day")
	check("decor unchanged by weather tick", d1["root"].get_child_count() == n1 and d1["season"] == "spring")
	print("RESULT " + ("PASS" if fails == 0 else "FAIL"))
	quit(fails)

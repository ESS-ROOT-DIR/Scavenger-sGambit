extends SceneTree
## Rain emitter follows player truth, standalone.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	var scene: PackedScene = load("res://game/farm.tscn")
	var farm = scene.instantiate()
	farm.farm_day = load("res://game/farm_weather.gd").spring_start_day()
	farm.weather = "rain"
	farm.phase = "day"
	farm._build_sky(10.0)
	farm.player = CharacterBody3D.new()
	farm.add_child(farm.player)
	farm.player.position = Vector3(37.3, 2, -22.7)
	farm._sky_fx(0.016)
	check("emitter follows player snapped",
		farm._rain_fx.position.x == 36.0
		and farm._rain_fx.position.z == -24.0,
		farm._rain_fx.position)
	check("emitter height consistent", farm._rain_fx.position.y == 14.0)
	# Lite rain: full sheet allocated, 0.35 of it emitting.
	check("density lite ratio", farm._rain_fx.amount == 1400
		and is_equal_approx(farm._rain_fx.amount_ratio, 0.35)
		and farm._rain_fx.emitting)
	farm.player.position = Vector3(37.9, 2, -22.1)
	farm._sky_fx(0.016)
	check("small move no popping same cell",
		farm._rain_fx.position.x == 36.0)
	farm.free()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

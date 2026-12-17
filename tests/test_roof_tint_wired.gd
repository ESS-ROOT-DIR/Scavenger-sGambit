extends SceneTree
## Roof tint wired structures truth, standalone.
const FarmWeather := preload("res://game/farm_weather.gd")
const SeasonClock := preload("res://game/season_clock.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	SeasonClock.set_spring_start(1798000000)
	var scene: PackedScene = load("res://game/farm.tscn")
	var farm = scene.instantiate()
	var cap := MeshInstance3D.new()
	cap.name = "SnowRoofHut"
	var box := BoxMesh.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.94, 0.96, 1.0)
	box.material = mat
	cap.mesh = box
	farm.add_child(cap)
	farm._apply_roof_tint("winter", 40)
	check("winter cap visible full", cap.visible and cap.scale.y == 1.0)
	farm._apply_roof_tint("winter", 5)
	check("cover ramp half scale", absf(cap.scale.y - 0.5) < 0.001, cap.scale.y)
	farm._apply_roof_tint("spring", 40)
	check("spring cap hidden", not cap.visible)
	farm.free()
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

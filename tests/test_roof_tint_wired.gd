extends SceneTree
## Roof tint wired structures truth, standalone.
const FarmWeather := preload("res://game/farm_weather.gd")
const SeasonClock := preload("res://game/season_clock.gd")
const Accum := preload("res://game/season_accumulation.gd")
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
	# Pre-owned roof material: _apply_roof_tint otherwise
	# duplicates it into a surface override, and freeing
	# that duplicate errors in the headless dummy
	# renderer (material null). Tint still applies.
	cap.set_surface_override_material(0, mat)
	cap.set_meta("roof_mat_own", true)
	cap.set_meta("roof_base_albedo", mat.albedo_color)
	farm.add_child(cap)
	farm.meta.world_seed = 4242
	farm.farm_day = FarmWeather.spring_start_day() + 252 + 40
	farm._apply_roof_tint("winter", 40)
	var expected := Accum.snow_cover(4242, farm.farm_day - 40, 40)
	check("winter cap scale accumulation cover",
		absf(cap.scale.y - maxf(expected, 0.02)) < 0.001, [cap.scale.y, expected])
	check("accumulation persisted meta", farm.meta.season_accum.has("snow_cover"))
	farm._apply_roof_tint("spring", 40)
	check("spring cap hidden", not cap.visible)
	farm.free()
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

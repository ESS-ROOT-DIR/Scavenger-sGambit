extends SceneTree
## Roof season tint truth, standalone.
const Roof := preload("res://game/roof_season_tint.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	check("winter full snow cover mid", Roof.snow_cover("winter", 40) == 1.0)
	check("snow builds not pop in",
		Roof.snow_cover("winter", 0) == 0.0 and Roof.snow_cover("winter", 5) == 0.5)
	check("snow melts season edge",
		Roof.snow_cover("winter", 83) == 0.0 and Roof.snow_cover("winter", 78) == 0.5)
	check("winter roof tint snowy", Roof.roof_tint("winter", 40).b > 0.95)
	check("autumn leaf scatter tint",
		Roof.roof_tint("autumn", 60).r > Roof.roof_tint("autumn", 60).b)
	check("spring summer no roof tint",
		Roof.roof_tint("spring", 40) == Color.WHITE
		and Roof.roof_tint("summer", 40) == Color.WHITE)
	check("no snow other seasons", Roof.snow_cover("spring", 40) == 0.0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

extends SceneTree
## FAILS LOUD until decor caller exists in farm.gd (schema wire).
## Greenhouse stays parked: no caller expected.
func _init() -> void:
	var src := FileAccess.get_file_as_string("res://game/farm.gd")
	var has_decor := src.contains("farm_season_decor")
	print(("PASS " if has_decor else "FAIL ") + "decor caller in farm.gd")
	print("PASS greenhouse parked no caller" if not src.contains("greenhouse_visuals") else "FAIL greenhouse wired early")
	quit(0 if has_decor else 1)

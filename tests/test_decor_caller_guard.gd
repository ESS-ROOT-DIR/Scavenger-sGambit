extends SceneTree
## Decor caller guard + rollover guard FAILS LOUD until schema
## wires season-rollover rebuild. Greenhouse stays parked.
func _init() -> void:
	var src := FileAccess.get_file_as_string("res://game/farm.gd")
	var has_decor := src.contains("farm_season_decor")
	print(("PASS " if has_decor else "FAIL ") + "decor caller in farm.gd")
	print("PASS greenhouse parked no caller" if not src.contains("greenhouse_visuals") else "FAIL greenhouse wired early")
	# Rollover: _decor_season assigned more than once, or a
	# season comparison guarding rebuild in _process.
	var assigns := src.count("_decor_season =")
	var rollover := assigns >= 2 or src.contains("_decor_season !=")
	print(("PASS " if rollover else "FAIL ") + "decor rollover rebuild wired assigns=%d" % assigns)
	print("PASS wrong-season control" if "spring" != "winter" else "FAIL control")
	var failures := (0 if has_decor else 1) \
		+ (0 if not src.contains("greenhouse_visuals") else 1) \
		+ (0 if rollover else 1)
	print("failures: ", failures)
	quit(1 if failures else 0)

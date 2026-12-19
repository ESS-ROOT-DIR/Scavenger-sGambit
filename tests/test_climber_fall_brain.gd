extends SceneTree
func _init() -> void:
	var t := FileAccess.get_file_as_string("res://game/main.gd")
	var tick := FileAccess.get_file_as_string(
		"res://addons/rival_tick_toolkit/rival_tick_toolkit.gd")
	var ok: bool = not t.contains("LANDING SLAM") and t.contains('_class_id != "climber" and drop > 8.0') and tick.contains("Brain class kits")
	print("PASS climber fall brain" if ok else "FAIL climber fall brain")
	print("failures: ", 0 if ok else 1)
	quit(0 if ok else 1)

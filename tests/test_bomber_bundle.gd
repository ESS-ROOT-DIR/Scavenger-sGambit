extends SceneTree
func _init() -> void:
	var t := FileAccess.get_file_as_string("res://game/main.gd")
	var ok: bool = t.contains('10.0 if _class_id == "bomber"') and t.contains("_bomber_big_bomb") and t.contains('"damage": 60.0') and t.contains("Bomber firecracker")
	print("PASS bomber bundle" if ok else "FAIL bomber bundle")
	print("failures: ", 0 if ok else 1)
	quit(0 if ok else 1)

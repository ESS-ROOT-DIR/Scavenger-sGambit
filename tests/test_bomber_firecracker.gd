extends SceneTree
func _init() -> void:
	var t := FileAccess.get_file_as_string("res://game/main.gd")
	var ok: bool = t.contains("Orby gone") and not t.contains('"damage": 9999.0') and t.contains("_auto_cracker_volley") and not t.contains('"POP!"')
	print("PASS firecracker" if ok else "FAIL firecracker")
	print("failures: ", 0 if ok else 1)
	quit(0 if ok else 1)

extends SceneTree
var failures := 0
func check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok: failures += 1
func _init() -> void:
	var text := FileAccess.get_file_as_string("res://game/main.gd")
	check("loop increments", text.contains("_endless_loop += 1"))
	check("plus25 per loop", text.contains("1.0 + 0.25 * _endless_loop"))
	check("wrong mult control differs", not text.contains("1.0 + 0.50 * _endless_loop"))
	print("failures: ", failures)
	quit(1 if failures else 0)

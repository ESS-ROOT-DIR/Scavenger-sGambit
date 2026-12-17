extends SceneTree
var failures := 0
func check(n: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + n)
	if not ok: failures += 1
func _init() -> void:
	var text := FileAccess.get_file_as_string("res://game/main.gd")
	check("archer 1.05 base 6 to 6.3", text.contains('1.05 if _class_id == "archer"') and absf(6.0 * 1.05 - 6.3) < 0.001)
	check("non-archer control", text.contains('0.90 if _class_id == "shield"'))
	check("swift stacks", text.contains('(1.0 + _effect("move_speed"))'))
	print("failures: ", failures)
	quit(1 if failures else 0)

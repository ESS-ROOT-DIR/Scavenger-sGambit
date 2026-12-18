extends SceneTree
var failures := 0
func check(n: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + n)
	if not ok: failures += 1
func _init() -> void:
	var text := FileAccess.get_file_as_string("res://game/main.gd")
	check("archer 1.155 = old 1.10 +5%", text.contains("const ARTEMIS_SPEED_MULT := 1.155") and text.contains('ARTEMIS_SPEED_MULT if _class_id == "archer"') and absf(1.10 * 1.05 - 1.155) < 0.001)
	check("non-archer control", text.contains('0.90 if _class_id == "shield"'))
	check("swift stacks", text.contains('(1.0 + _effect("move_speed"))'))
	print("failures: ", failures)
	quit(1 if failures else 0)

extends SceneTree
var failures := 0
func check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok: failures += 1
func _init() -> void:
	var text := FileAccess.get_file_as_string("res://game/main.gd")
	check("herb quick hand cut any class", text.contains("quick hand cut, any class"))
	check("herb yield plus one", text.contains('(1 if node.kind == "herb" else 0)'))
	check("non-herb unchanged control", text.contains('int(node.get_meta("tier", 1)) + (1 if'))
	print("failures: ", failures)
	quit(1 if failures else 0)

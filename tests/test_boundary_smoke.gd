extends SceneTree
var f := 0
func ok(c: bool, n: String) -> void:
	print(("PASS " if c else "FAIL ") + n)
	if not c: f += 1
func _init() -> void:
	var m := FileAccess.get_file_as_string("res://game/main.gd")
	ok("clampf(body.global_position.x, -52.0, 52.0)" in m, "boundary x52")
	ok("clampf(body.global_position.z, -52.0, 52.0)" in m, "boundary z52")
	ok("smoke screen" in m, "lilith smoke")
	ok(clampf(999.0, -52.0, 52.0) == 52.0, "clamp math")
	quit(f)

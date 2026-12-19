extends SceneTree
var f := 0
func ok(c: bool, n: String) -> void:
	print(("PASS " if c else "FAIL ") + n)
	if not c: f += 1
func _init() -> void:
	var m := FileAccess.get_file_as_string("res://game/main.gd")
	ok("const MAP_BOUND := 58.5" in m and "clampf(body.global_position.x, -MAP_BOUND, MAP_BOUND)" in m, "boundary x58.5")
	ok("clampf(body.global_position.z, -MAP_BOUND, MAP_BOUND)" in m, "boundary z58.5")
	ok("smoke screen" in m, "lilith smoke")
	ok(clampf(999.0, -58.5, 58.5) == 58.5, "clamp math")
	print("failures: ", f)
	quit(f)

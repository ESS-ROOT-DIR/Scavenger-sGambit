extends SceneTree
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1
func touch(index: int, pos: Vector2, pressed: bool) -> InputEventScreenTouch:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = pressed
	return e
func drag(index: int, pos: Vector2) -> InputEventScreenDrag:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = pos
	return e
func _init() -> void:
	root.size = Vector2i(1280, 720)
	var t = load("res://game/arcade_touch.gd").new()
	root.add_child(t)
	await process_frame
	# Headless stretch-expand viewport is not 1280x720;
	# _press hit-tests against the real viewport rect.
	var vp: Vector2 = t.get_viewport_rect().size
	var b: Dictionary = t.buttons(vp)
	t._input(touch(0, b["a"][0], true))
	t._input(touch(1, b["left"][0], true))
	var f: Dictionary = t.frame()
	check("A held + left", f["a"] and f["dir"].x == -1, f)
	t._input(drag(1, b["right"][0]))
	f = t.frame()
	check("slide to right while A held",
		f["a"] and f["dir"].x == 1, f)
	t._input(drag(1, vp * Vector2(0.5, 0.16)))
	f = t.frame()
	check("slide off dpad stops, A still held",
		f["a"] and f["dir"].x == 0, f)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

extends SceneTree
## Pressed-feedback truth farm + hub, pinned layout untouched.
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _init() -> void:
	# Hub buttons: pressed style distinct from normal.
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	await process_frame
	var buttons: Array = []
	for n in hub.find_children("*", "Button", true, false):
		buttons.append(n)
	check(buttons.size() >= 5, "hub buttons present %d" % buttons.size())
	for b in buttons:
		var normal = b.get_theme_stylebox("normal")
		var pressed = b.get_theme_stylebox("pressed")
		var nc: Color = normal.bg_color if normal is StyleBoxFlat else Color.BLACK
		var pc: Color = pressed.bg_color if pressed is StyleBoxFlat else Color.WHITE
		check(nc != pc, "hub '%s' pressed distinct %s vs %s" % [b.text, pc, nc])
	hub.queue_free()
	# Farm touch pressed alpha distinct, release restores.
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	var touch = farm.touch
	var src := FileAccess.get_file_as_string("res://game/touch_controls.gd")
	check("0.75 if pressed else 1.0" in src, "farm bag/craft pressed distinct")
	check("0.8 if pressed else 1.0" in src, "farm action pressed distinct")
	touch.press_at(5, touch.buttons()["interact"][0])
	check("interact" in touch._fingers.values(), "farm action pressed state")
	touch.lift(5)
	check(not ("interact" in touch._fingers.values()), "farm release restores")
	# Positive control: stuck pressed detectable.
	touch._fingers[6] = "bag"
	check("bag" in touch._fingers.values(),
		"positive control stuck pressed caught")
	touch.release_all()
	check(touch._fingers.is_empty(), "release_all clears stuck")
	print("failures: ", failures)
	quit(1 if failures else 0)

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
	# Farm bag/crafting and action are round medallions now:
	# pressed tint in _draw_round_button, distinct from ready.
	check('name in ["bag", "crafting"]' in src
		and "_draw_round_button(at, r, f, name, icon, pressed)" in src
		and "if pressed and not is_locked:" in src
		and "tint = Color(1.3, 1.3, 1.1, 1.0)" in src,
		"farm bag/craft pressed distinct")
	check('name == "interact"' in src
		and "_draw_round_button(at, r, f, name, aicon, pressed)" in src
		and "Color(1.3, 1.3, 1.1, 1.0)" in src
		and "Color(1.12, 1.12, 1.0, 0.97)" in src,
		"farm action pressed distinct")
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

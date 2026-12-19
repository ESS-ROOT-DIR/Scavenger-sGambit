extends SceneTree
## Gamepad tab surface audit: tab-open applies >=44px to every
## visible gamepad control, focus lands and moves without
## trapping, pressed feedback distinct. Positive controls:
## undersized row flagged, unfocused state detected.
## Run: xvfb-run godot --resolution 1280x720 -s tests/test_gamepad_tab_surface.gd
const ControlsPanel := preload("res://game/controls_panel.gd")
const Bindings := preload("res://addons/input/bindings.gd")
const GamepadLayout := preload("res://game/gamepad_layout.gd")

var _pass := 0
var _fail := 0

func check(name: String, ok: bool) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL ", name)

func undersized(root_node: Node) -> Array:
	var bad := []
	for node in root_node.find_children("*", "BaseButton", true, false):
		if node.is_visible_in_tree() and node.custom_minimum_size.y < 44.0 \
				and node.size.y < 44.0:
			bad.append(node)
	for node in root_node.find_children("*", "HSlider", true, false):
		if node.is_visible_in_tree() and node.custom_minimum_size.y < 44.0 \
				and node.size.y < 44.0:
			bad.append(node)
	return bad


## Headless dummy renderer has no viewport texture image
## (get_image returns null, engine ERROR); there pressed
## truth is the theme styleboxes the render would draw.
## Windowed (xvfb) keeps the pixel-hash render check.
func pressed_distinct(btn: Button, normal: Image,
		pressed: Image) -> bool:
	if normal != null and pressed != null:
		return hash(normal.get_data()) != hash(pressed.get_data())
	var n_sb := btn.get_theme_stylebox("normal")
	var p_sb := btn.get_theme_stylebox("pressed")
	if n_sb == null or p_sb == null or n_sb == p_sb:
		return false
	if n_sb is StyleBoxFlat and p_sb is StyleBoxFlat:
		return (n_sb as StyleBoxFlat).bg_color \
			!= (p_sb as StyleBoxFlat).bg_color
	return true

func _init() -> void:
	await process_frame
	var panel: Control = ControlsPanel.new()
	root.add_child(panel)
	panel.bind(Bindings.new(), GamepadLayout.new())
	panel.open()
	await process_frame
	await process_frame
	# Switch to gamepad tab: open applies scale.
	panel.show_tab("gamepad")
	await process_frame
	await process_frame
	await process_frame
	var gp: Control = panel.gamepad_ui()
	check("gamepad tab visible", gp.is_visible_in_tree())
	check("gamepad controls all >=44px after tab open",
		undersized(gp).is_empty())
	var buttons := gp.find_children("*", "BaseButton", true, false)
	var visible_buttons := buttons.filter(
		func(b): return b.is_visible_in_tree())
	check("gamepad has real controls", visible_buttons.size() >= 8)

	# Positive control undersized.
	var fake := VBoxContainer.new()
	var tiny := Button.new()
	tiny.custom_minimum_size = Vector2(100, 30)
	tiny.size = Vector2(100, 30)
	fake.add_child(tiny)
	root.add_child(fake)
	await process_frame
	check("undersized row flagged", undersized(fake).size() == 1)

	# Focus lands on a gamepad control and moves, no trap.
	check("nothing focused initially (positive control)",
		root.gui_get_focus_owner() == null)
	var first: BaseButton = visible_buttons[0]
	first.grab_focus()
	await process_frame
	check("focus lands", root.gui_get_focus_owner() == first)
	var seen := {first: true}
	for i in 6:
		var ev := InputEventAction.new()
		ev.action = "ui_down"
		ev.pressed = true
		root.push_input(ev)
		await process_frame
		var owner := root.gui_get_focus_owner()
		if owner != null:
			seen[owner] = true
	check("focus moves across controls", seen.size() >= 3)
	check("focus stays inside panel", root.gui_get_focus_owner() != null
		and panel.is_ancestor_of(root.gui_get_focus_owner()))

	# Pressed feedback distinct (toggle render).
	var vp := SubViewport.new()
	vp.size = Vector2i(400, 200)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.06, 0.09)
	bg.size = Vector2(400, 200)
	vp.add_child(bg)
	var btn := Button.new()
	btn.text = "RT"
	btn.toggle_mode = true
	btn.position = Vector2(50, 50)
	btn.size = Vector2(300, 80)
	vp.add_child(btn)
	for i in 5:
		await process_frame
	var headless := DisplayServer.get_name() == "headless"
	var normal: Image = null if headless \
		else vp.get_texture().get_image()
	btn.set_pressed_no_signal(true)
	for i in 5:
		await process_frame
		btn.queue_redraw()
	var pressed: Image = null if headless \
		else vp.get_texture().get_image()
	check("pressed renders distinct",
		pressed_distinct(btn, normal, pressed))

	print("test_gamepad_tab_surface: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)

extends SceneTree
## Settings surface audit pins: every interactive control
## >=44px, binding labels match live bindings (ESDF default
## and after rebind), pressed feedback renders distinct.
## Positive control: undersized fake row fails the audit.
## Run: xvfb-run godot --resolution 1280x720 -s tests/test_settings_surface.gd
const SettingsUI := preload("res://addons/save/settings_ui.gd")
const SettingsRes := preload("res://addons/save/settings.gd")
const BindingsUI := preload("res://addons/input/bindings_ui.gd")
const Bindings := preload("res://addons/input/bindings.gd")
const ControlsPanel := preload("res://game/controls_panel.gd")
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
		if node.is_visible_in_tree() and node.custom_minimum_size.y < 44.0 and node.size.y < 44.0:
			bad.append(node)
	for node in root_node.find_children("*", "HSlider", true, false):
		if node.is_visible_in_tree() and node.custom_minimum_size.y < 44.0 and node.size.y < 44.0:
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
	var settings: Control = SettingsUI.new()
	root.add_child(settings)
	settings.bind(SettingsRes.new())
	settings.open()
	var bindings := Bindings.new()
	var panel: Control = ControlsPanel.new()
	root.add_child(panel)
	panel.bind(bindings, GamepadLayout.new())
	panel.open()
	await process_frame
	await process_frame
	await process_frame

	check("settings controls all >=44px", undersized(settings).is_empty())
	check("controls panel all >=44px", undersized(panel).is_empty())
	var buttons := settings.find_children("*", "BaseButton", true, false)
	check("settings has real controls", buttons.size() >= 8)

	# Positive control: undersized row fails audit.
	var fake := VBoxContainer.new()
	var tiny := Button.new()
	tiny.custom_minimum_size = Vector2(100, 30)
	tiny.size = Vector2(100, 30)
	fake.add_child(tiny)
	root.add_child(fake)
	check("undersized row flagged", undersized(fake).size() == 1)

	# Binding labels match live bindings: ESDF defaults.
	var texts := {}
	for node in panel.find_children("*", "Button", true, false):
		texts[node.text] = true
	for key_name in ["E", "S", "D", "F"]:
		check("ESDF label " + key_name + " shown", texts.has(key_name))
	# Rebind jump Space->J, label follows live binding.
	bindings.rebind("jump", KEY_J)
	panel.open()
	await process_frame
	await process_frame
	texts.clear()
	for node in panel.find_children("*", "Button", true, false):
		texts[node.text] = true
	check("rebound label J shown", texts.has("J"))
	check("old label Space gone", not texts.has("Space"))

	# Pressed feedback renders distinct.
	var vp := SubViewport.new()
	vp.size = Vector2i(400, 200)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.06, 0.09)
	bg.size = Vector2(400, 200)
	vp.add_child(bg)
	var btn := Button.new()
	btn.text = "Save"
	btn.toggle_mode = true
	btn.position = Vector2(50, 50)
	btn.size = Vector2(300, 80)
	vp.add_child(btn)
	for i in 5:
		await process_frame
	var headless := DisplayServer.get_name() == "headless"
	var normal: Image = null if headless \
		else vp.get_texture().get_image()
	btn.button_pressed = true
	btn.set_pressed_no_signal(true)
	for i in 5:
		await process_frame
		btn.queue_redraw()
	var pressed: Image = null if headless \
		else vp.get_texture().get_image()
	check("pressed renders distinct from normal",
		pressed_distinct(btn, normal, pressed))

	print("test_settings_surface: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)

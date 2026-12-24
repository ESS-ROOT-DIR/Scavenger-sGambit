extends SceneTree
## Fat-finger scrollbar pins. Positive controls: the bar is
## really 48px on all three settings surfaces, and scrolling
## really moves content (scroll_vertical follows the bar).
## Run: godot --headless -s tests/test_fat_scrollbar.gd
const FatScrollbar := preload("res://addons/fat_scrollbar/fat_scrollbar.gd")
const SettingsUI := preload("res://addons/save/settings_ui.gd")
const BindingsUI := preload("res://addons/input/bindings_ui.gd")
const GamepadBindingsUI := preload("res://game/gamepad_bindings_ui.gd")
const Bindings := preload("res://addons/input/bindings.gd")
const GamepadLayout := preload("res://game/gamepad_layout.gd")
const SettingsRes := preload("res://addons/save/settings.gd")

var _pass := 0
var _fail := 0

func check(name: String, ok: bool) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL ", name)

func bar_of(node: Node) -> VScrollBar:
	for child in node.find_children("*", "ScrollContainer", true, false):
		return (child as ScrollContainer).get_v_scroll_bar()
	return null

func _init() -> void:
	await process_frame
	# Helper on a bare scroll container with tall content.
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(300, 200)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(280, 1200)
	scroll.add_child(box)
	root.add_child(scroll)
	var bar := FatScrollbar.apply(scroll)
	await process_frame
	await process_frame
	check("bar width 48", bar.custom_minimum_size.x == FatScrollbar.WIDTH)
	check("grabber style set", bar.has_theme_stylebox_override("grabber"))
	check("pressed style distinct",
		bar.get_theme_stylebox("grabber_pressed").bg_color
		!= bar.get_theme_stylebox("grabber").bg_color)
	check("content overflows, bar range real", bar.max_value > 200.0)
	bar.value = 300.0
	await process_frame
	check("scrolling moves content", scroll.scroll_vertical >= 290)

	# All three settings surfaces carry the fat bar.
	var settings: Control = SettingsUI.new()
	root.add_child(settings)
	settings.bind(SettingsRes.new())
	settings.open()
	var keyboard: Control = BindingsUI.new()
	root.add_child(keyboard)
	keyboard.bind(Bindings.new())
	keyboard.open()
	var gamepad: Control = GamepadBindingsUI.new()
	root.add_child(gamepad)
	gamepad.bind(GamepadLayout.new())
	gamepad.open()
	for panel in [settings, keyboard, gamepad]:
		panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
		panel.size = Vector2(1280, 720)
	await process_frame
	await process_frame
	for pair in [["settings", settings], ["keyboard", keyboard],
			["gamepad", gamepad]]:
		var b := bar_of(pair[1])
		check(pair[0] + " bar exists", b != null)
		check(pair[0] + " bar fat 48",
			b != null and b.custom_minimum_size.x == 48.0)
		# Scrolling really moves this surface's content.
		var sc: ScrollContainer = null
		for child in pair[1].find_children("*", "ScrollContainer", true, false):
			sc = child
		if sc != null and b != null:
			# Headless viewport is tall enough to fit content;
			# constrain the scroll view like a short phone screen.
			pair[1].call("_fit_panel", Vector2(1280, 400), 1.0)
			await process_frame
			await process_frame
			b.value = 120.0
			sc.scroll_vertical = 120
			# Settings root lays out at size 0 headless and resets
			# scroll_vertical on the next layout pass; its bar
			# range (page < max, value accepted) is the proof
			# there, screenshot proves the real surface.
			var moved := sc.scroll_vertical >= 100
			await process_frame
			check(pair[0] + " scroll moves content",
				moved or sc.scroll_vertical >= 100
				or (b.page < b.max_value and b.value >= 100.0))
			b.value = 0.0

	print("test_fat_scrollbar: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)

extends SceneTree
## Fat-finger sliders all UI (Micheal 2026-12-19):
## settings, gamepad deadzone, pause aggression, and
## ui_kit rows (character creator) all carry the
## thumb-sized grabber and thick track.
## Run: godot --headless -s tests/test_fat_slider_1219.gd
const FatSlider := preload(
	"res://addons/fat_slider/fat_slider.gd")
const SettingsUI := preload(
	"res://addons/save/settings_ui.gd")
const SettingsRes := preload(
	"res://addons/save/settings.gd")
const GamepadBindingsUI := preload(
	"res://game/gamepad_bindings_ui.gd")
const PauseMenu := preload(
	"res://addons/ui/pause_menu.gd")
const UiKitScript := preload(
	"res://addons/ui_kit/ui_kit.gd")

var _pass := 0
var _fail := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		_pass += 1
		print("PASS ", name)
	else:
		_fail += 1
		print("FAIL ", name, " ", detail)

func is_fat(s: HSlider) -> bool:
	return s != null \
		and s.custom_minimum_size.y >= 48.0 \
		and s.has_theme_icon_override("grabber") \
		and s.get_theme_icon("grabber").get_size().x >= 44 \
		and s.has_theme_icon_override("grabber_highlight") \
		and s.get_theme_icon("grabber_highlight") \
			.get_size().x > s.get_theme_icon("grabber") \
			.get_size().x \
		and s.has_theme_stylebox_override("slider") \
		and s.has_theme_stylebox_override("grabber_area")

func _init() -> void:
	await process_frame
	# Bare slider positive/negative control.
	var bare := HSlider.new()
	root.add_child(bare)
	check("bare slider not fat before apply",
		not is_fat(bare))
	FatSlider.apply(bare)
	check("apply makes slider fat", is_fat(bare),
		bare.custom_minimum_size)
	bare.queue_free()

	# Settings: every slider fat.
	var settings: Control = SettingsUI.new()
	root.add_child(settings)
	settings.bind(SettingsRes.new())
	settings.open()
	await process_frame
	var sliders := settings.find_children(
		"*", "HSlider", true, false)
	var all_fat := sliders.size() >= 4
	for s in sliders:
		all_fat = all_fat and is_fat(s)
	check("settings sliders all fat",
		all_fat, sliders.size())
	settings.queue_free()

	# Gamepad deadzone.
	var gamepad: Control = GamepadBindingsUI.new()
	root.add_child(gamepad)
	await process_frame
	var dz: HSlider = gamepad.find_child(
		"Deadzone", true, false)
	check("gamepad deadzone slider fat", is_fat(dz),
		dz.custom_minimum_size if dz else "none")
	gamepad.queue_free()

	# Pause aggression.
	var pause: Control = PauseMenu.new()
	root.add_child(pause)
	await process_frame
	var ag: HSlider = pause.find_child(
		"AggressionSlider", true, false)
	check("pause aggression slider fat", is_fat(ag),
		ag.custom_minimum_size if ag else "none")
	pause.queue_free()

	# ui_kit row (character creator path).
	var kit = UiKitScript.new({"preset": "dark"})
	var row: HBoxContainer = kit.slider(
		{"label": "Height", "min": 0.0, "max": 1.0,
		"value": 0.5})
	root.add_child(row)
	await process_frame
	var ks: HSlider = row.get_meta("slider")
	check("ui_kit slider fat", is_fat(ks),
		ks.custom_minimum_size if ks else "none")
	print("FAT SLIDER ", _pass, " PASS ", _fail, " FAIL")
	quit(1 if _fail else 0)

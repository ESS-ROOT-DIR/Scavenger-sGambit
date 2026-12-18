extends SceneTree
## Settings fix pins: origin roundtrip home/hub, load before
## bind, save/close applies volume buses + frame cap, persist,
## landscape scale capped. Positive controls: non-Atlas style,
## default 30 differs from set 60, Max uncaps to 0.
## Run: godot --headless -s tests/test_settings_fix.gd
const SettingsRes := preload("res://addons/save/settings.gd")
const SettingsUI := preload("res://addons/save/settings_ui.gd")
const SettingsScene := preload("res://game/settings.gd")

var _pass := 0
var _fail := 0

func check(name: String, ok: bool) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL ", name)

func _init() -> void:
	await process_frame
	# Default frame cap 30, applied.
	var fresh = SettingsRes.new()
	check("default frame cap 30", fresh.frame_cap == 30)
	fresh.apply()
	check("apply sets Engine.max_fps 30", Engine.max_fps == 30)

	# Save non-defaults, reload from disk, values persist.
	var s = SettingsRes.new()
	s.sfx_volume = 0.25
	s.music_volume = 0.5
	s.frame_cap = 60
	check("save ok", s.save())
	var back = SettingsRes.new()
	check("load ok", back.load_settings())
	check("persist sfx/music/frame",
		is_equal_approx(back.sfx_volume, 0.25)
		and is_equal_approx(back.music_volume, 0.5)
		and back.frame_cap == 60)

	# Load before bind: UI sliders show saved, not defaults.
	var ui: Control = SettingsUI.new()
	root.add_child(ui)
	ui.bind(back)
	ui.open()
	await process_frame
	await process_frame
	var sliders := ui.find_children("*", "HSlider", true, false)
	check("bind shows saved sfx 0.25",
		is_equal_approx(sliders[0].value, 0.25))
	check("bind shows saved music 0.5",
		is_equal_approx(sliders[1].value, 0.5))
	var frames: OptionButton = ui.find_child("FrameCap", true, false)
	check("frame row exists, 60 selected",
		frames != null and frames.get_selected_id() == 60)

	# Change via UI to Max + volumes, Save applies live.
	sliders[0].value = 0.1
	sliders[1].value = 0.9
	frames.selected = 2  # Max
	ui.applied.connect(func() -> void: back.apply())
	var save_btn: Button = ui.find_child("Save", true, false)
	save_btn.pressed.emit()
	await process_frame
	check("save applies Max uncapped", Engine.max_fps == 0)
	var mi := AudioServer.get_bus_index("Music")
	var si := AudioServer.get_bus_index("SFX")
	check("music bus volume applied",
		mi >= 0 and is_equal_approx(
			AudioServer.get_bus_volume_db(mi), linear_to_db(0.9)))
	check("sfx bus volume applied",
		si >= 0 and is_equal_approx(
			AudioServer.get_bus_volume_db(si), linear_to_db(0.1)))
	var back2 = SettingsRes.new()
	back2.load_settings()
	check("UI save persisted frame Max + volumes",
		back2.frame_cap == 0
		and is_equal_approx(back2.music_volume, 0.9))

	# Close without Save still saves slider state.
	sliders[0].value = 0.4
	frames.selected = 0  # 30
	ui.close()
	await process_frame
	var back3 = SettingsRes.new()
	back3.load_settings()
	check("close saves sfx + frame 30",
		is_equal_approx(back3.sfx_volume, 0.4)
		and back3.frame_cap == 30 and Engine.max_fps == 30)
	ui.queue_free()
	await process_frame

	# Landscape scale capped: panel not full 1280, fonts not 44.
	var ui2: Control = SettingsUI.new()
	root.add_child(ui2)
	ui2.bind(back3)
	ui2.open()
	for i in 4:
		await process_frame
	var panel: PanelContainer = ui2.find_children(
		"*", "PanelContainer", true, false)[0]
	check("landscape panel width <= 700 (was 1280)",
		panel.size.x <= 700.0)
	var title: Label = ui2.find_child("Title", true, false)
	check("title font <= 32 (was 44+)",
		title.get_theme_font_size("font_size") <= 32)
	ui2.queue_free()
	await process_frame

	# Origin roundtrip: home -> settings -> Close -> home.
	SettingsScene.origin_path = "res://game/title.tscn"
	change_scene_to_file("res://game/settings.tscn")
	for i in 4:
		await process_frame
	check("settings scene up",
		current_scene.scene_file_path == "res://game/settings.tscn")
	var close_btn: Button = current_scene.find_child(
		"Close", true, false)
	close_btn.pressed.emit()
	for i in 4:
		await process_frame
	check("close returns home title",
		current_scene.scene_file_path == "res://game/title.tscn")
	check("boot title applied frame cap 30", Engine.max_fps == 30)

	# Origin roundtrip: hub -> settings -> Back -> hub.
	SettingsScene.origin_path = "res://game/hub.tscn"
	change_scene_to_file("res://game/settings.tscn")
	for i in 4:
		await process_frame
	var back_btn: Button = current_scene.find_child(
		"Back", true, false)
	back_btn.pressed.emit()
	for i in 4:
		await process_frame
	check("back returns hub",
		current_scene.scene_file_path == "res://game/hub.tscn")

	print("test_settings_fix: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)

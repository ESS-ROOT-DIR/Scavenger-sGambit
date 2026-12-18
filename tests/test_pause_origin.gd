extends SceneTree
## Pause origin/resume/exit + volume apply parity pins.
## Pause Settings is the real SettingsUI: sliders show saved
## values, Save/Back/Close save + apply Music/SFX buses, and
## Back returns to the panel it was opened from (pause, main,
## hub), never the match or the wrong menu. Subpanels opened
## from pause return to pause. Resume unpauses, Exit goes home.
## Run: godot --headless -s tests/test_pause_origin.gd
const SettingsRes := preload("res://addons/save/settings.gd")
const PauseToolkit := preload("res://addons/pause_toolkit/pause_toolkit.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func panel_button(main: Node, text: String) -> Button:
	for child in main._panel_box.get_children():
		if child is Button and child.text == text:
			return child
	return null

func panel_texts(main: Node) -> Array:
	var texts: Array = []
	for child in main._panel_box.get_children():
		if child is Button:
			texts.append(child.text)
	return texts

func _init() -> void:
	# Toolkit module alone: origin wrap/take, entry order.
	var tk = PauseToolkit.new()
	var fired: Array = []
	var entries: Array = tk.pause_entries({
		"resume": func() -> void: fired.append("resume"),
		"bag": func() -> void: fired.append("bag"),
		"craft": func() -> void: fired.append("craft"),
		"skills": func() -> void: fired.append("skills"),
		"store": func() -> void: fired.append("store"),
		"settings": func() -> void: fired.append("settings"),
		"main_menu": func() -> void: fired.append("main_menu"),
		"exit": func() -> void: fired.append("exit")})
	var labels: Array = []
	for entry in entries:
		labels.append(entry[0])
	check("toolkit pause entries order",
		labels == ["Resume", "Bag", "Craft", "Skills", "Store",
			"Settings", "Main Menu", "Exit to Home"], labels)
	entries[1][1].call()
	check("toolkit subpanel wraps origin pause",
		fired == ["bag"] and tk.origin == "pause", tk.origin)
	check("toolkit take_origin consumes",
		tk.take_origin() == "pause" and tk.origin == "")
	entries[7][1].call()
	check("toolkit exit clears origin",
		fired == ["bag", "exit"] and tk.origin == "")

	# Saved non-defaults: sliders must show these, not defaults.
	var seed = SettingsRes.new()
	seed.sfx_volume = 0.25
	seed.music_volume = 0.5
	seed.frame_cap = 60
	seed.save()

	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 0
	main._start_run("shield")
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	main._started = true
	main._revealed = true
	main._panel.visible = false
	main._panel_id = ""
	paused = false
	await process_frame
	await process_frame

	# Pause button opens pause with Resume + Exit, world frozen.
	main._pause_btn.pressed.emit()
	await process_frame
	var texts := panel_texts(main)
	check("pause has resume settings main-menu exit",
		main._panel_id == "pause" and texts.has("Resume")
		and texts.has("Settings") and texts.has("Main Menu")
		and texts.has("Exit to Home"), texts)
	check("pause freezes tree", paused)

	# Settings from pause: real UI, saved sliders, still paused.
	panel_button(main, "Settings").pressed.emit()
	await process_frame
	await process_frame
	var sliders: Array = main._pause_toolkit.settings_ui.find_children(
		"*", "HSlider", true, false)
	check("pause settings shows saved volumes",
		main._pause_toolkit.settings_ui.visible and not main._panel.visible
		and sliders.size() >= 2
		and is_equal_approx(sliders[0].value, 0.25)
		and is_equal_approx(sliders[1].value, 0.5),
		[sliders[0].value, sliders[1].value] if sliders.size() >= 2 else sliders.size())
	check("settings keeps world paused, pause btn hidden",
		paused and not main._pause_btn.visible)

	# Volume apply parity: Save applies buses + persists, same
	# as title/hub settings. Positive control: values change.
	sliders[0].value = 0.1
	sliders[1].value = 0.9
	var save_btn: Button = main._pause_toolkit.settings_ui.find_child(
		"Save", true, false)
	save_btn.pressed.emit()
	await process_frame
	var mi := AudioServer.get_bus_index("Music")
	var si := AudioServer.get_bus_index("SFX")
	check("pause save applies music+sfx buses",
		is_equal_approx(AudioServer.get_bus_volume_db(mi),
			linear_to_db(0.9))
		and is_equal_approx(AudioServer.get_bus_volume_db(si),
			linear_to_db(0.1)),
		[AudioServer.get_bus_volume_db(mi),
			AudioServer.get_bus_volume_db(si)])
	var back = SettingsRes.new()
	back.load_settings()
	check("pause save persists volumes",
		is_equal_approx(back.music_volume, 0.9)
		and is_equal_approx(back.sfx_volume, 0.1))

	# Back returns to pause, not the match.
	var back_btn: Button = main._pause_toolkit.settings_ui.find_child(
		"Back", true, false)
	back_btn.pressed.emit()
	await process_frame
	check("settings back returns to pause",
		not main._pause_toolkit.settings_ui.visible and main._panel.visible
		and main._panel_id == "pause" and paused,
		[main._panel_id, main._panel.visible, paused])

	# Subpanels from pause return to pause.
	for label in ["Bag", "Craft", "Skills", "Store"]:
		panel_button(main, label).pressed.emit()
		await process_frame
		var sub_id: String = main._panel_id
		var back2 := panel_button(main, "Back")
		check(label + " from pause has Back",
			sub_id != "pause" and back2 != null, sub_id)
		if back2:
			back2.pressed.emit()
			await process_frame
		check(label + " back returns to pause",
			main._panel_id == "pause" and main._panel.visible
			and paused, main._panel_id)

	# Resume unpauses.
	panel_button(main, "Resume").pressed.emit()
	await process_frame
	await process_frame
	check("resume unpauses, panel gone",
		not paused and not main._panel.visible
		and main._panel_id == "")

	# Origin main: one Settings button, Close returns main.
	main._show_main_menu()
	await process_frame
	var settings_count := 0
	for t in panel_texts(main):
		if t == "Settings":
			settings_count += 1
	check("main menu one settings button", settings_count == 1,
		panel_texts(main))
	panel_button(main, "Settings").pressed.emit()
	await process_frame
	var close_btn: Button = main._pause_toolkit.settings_ui.find_child(
		"Close", true, false)
	close_btn.pressed.emit()
	await process_frame
	check("settings close returns main menu",
		main._panel_id == "main" and main._panel.visible,
		main._panel_id)

	# Origin hub: Back returns hub.
	main._show_hub()
	await process_frame
	panel_button(main, "Settings").pressed.emit()
	await process_frame
	back_btn = main._pause_toolkit.settings_ui.find_child("Back", true, false)
	back_btn.pressed.emit()
	await process_frame
	check("settings back returns hub",
		main._panel_id == "hub" and main._panel.visible,
		main._panel_id)

	# Exit to Home: title scene, tree unpaused. Last: scene swap.
	main._show_pause_panel()
	await process_frame
	panel_button(main, "Exit to Home").pressed.emit()
	for i in 6:
		await process_frame
	check("exit goes home unpaused",
		current_scene != null
		and current_scene.scene_file_path == "res://game/title.tscn"
		and not paused,
		current_scene.scene_file_path if current_scene else "none")

	print("test_pause_origin: %s" % ("FAILURES %d" % failures
		if failures else "ALL PASS"))
	quit(1 if failures else 0)

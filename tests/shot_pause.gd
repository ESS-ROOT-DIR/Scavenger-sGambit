extends SceneTree
## Screenshot tool: pause panel + pause settings (toolkit).
##   xvfb-run godot --resolution 1280x720 -s tests/shot_pause.gd
## Writes docs/shots/pause_panel.png + pause_settings.png.
func _init() -> void:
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
	main._show_pause_panel()
	for i in 12:
		await process_frame
	_save("res://docs/shots/pause_panel.png")
	main._open_from("pause", main._show_settings_panel)
	for i in 12:
		await process_frame
	_save("res://docs/shots/pause_settings.png")
	quit(0)

func _save(path: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(path)
	print("SHOT ", path, " ", img.get_size())

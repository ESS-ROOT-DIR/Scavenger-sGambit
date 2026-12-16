extends SceneTree
## Screenshot tool: Controls surface, gamepad tab, mid-conflict
## so the refusal + Swap offer are visible eyes-on.
##   xvfb-run godot --resolution 1280x720 -s tests/shot_gamepad_bindings.gd
func _init() -> void:
	var dir := OS.get_environment("SHOT_DIR")
	if dir.is_empty():
		dir = "res://docs/shots"
	var scene: Node = load("res://game/settings.tscn").instantiate()
	root.add_child(scene)
	for i in 12:
		await process_frame
	scene._open_controls()
	for i in 6:
		await process_frame
	scene._bindings_ui.show_tab("gamepad")
	for i in 6:
		await process_frame
	var ui: Control = scene._bindings_ui.gamepad_ui()
	ui.start_capture("jump")
	var ev := InputEventJoypadButton.new()
	ev.button_index = JOY_BUTTON_B
	ev.pressed = true
	ui._input(ev)
	for i in 12:
		await process_frame
	var img := root.get_texture().get_image()
	var path := dir + "/settings_gamepad.png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_size())
	quit(0)

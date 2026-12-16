extends SceneTree
## Screenshot tool: main HUD settings + Controls/key bindings.
##   xvfb-run godot --resolution 1280x720 -s tests/shot_settings_input.gd
## Writes docs/shots/settings_input.png and
## docs/shots/settings_controls.png (SHOT_DIR overrides).
func _init() -> void:
	var dir := OS.get_environment("SHOT_DIR")
	if dir.is_empty():
		dir = "res://docs/shots"
	var scene: Node = load("res://game/settings.tscn").instantiate()
	root.add_child(scene)
	for i in 12:
		await process_frame
	_save(dir + "/settings_input.png")
	scene._open_controls()
	for i in 12:
		await process_frame
	_save(dir + "/settings_controls.png")
	quit(0)

func _save(path: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(path)
	print("SHOT ", path, " ", img.get_size())

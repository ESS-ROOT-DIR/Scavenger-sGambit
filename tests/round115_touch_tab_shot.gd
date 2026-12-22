extends SceneTree
## Screenshot tool: Controls surface, touch tab.
##   xvfb-run godot --resolution 1280x720 -s tests/round115_touch_tab_shot.gd
func _init() -> void:
	var scene: Node = load("res://game/settings.tscn").instantiate()
	root.add_child(scene)
	for i in 12:
		await process_frame
	scene._open_controls()
	for i in 6:
		await process_frame
	scene._bindings_ui.show_tab("touch")
	for i in 12:
		await process_frame
	var img := root.get_texture().get_image()
	var path := "res://docs/shots/round115_touch_tab.png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_size())
	quit(0)

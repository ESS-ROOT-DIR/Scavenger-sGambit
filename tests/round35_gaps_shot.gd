extends SceneTree
## Round thirty-five eyes: rivals same hearts,
## classes popup framed phone aspect.
func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(path)
	print("SHOT ", path, " ", img.get_size())

func _init() -> void:
	root.size = Vector2i(1280, 720)
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	for i in 30:
		await process_frame
	for b in hub.find_children("*", "Button", true, false):
		if b.text == "Rivals":
			b.pressed.emit()
			break
	for i in 20:
		await process_frame
	await _shot("res://docs/shots/round35_rivals.png")
	hub._toggle_rivals()
	root.size = Vector2i(2400, 1080)
	for i in 10:
		await process_frame
	for b in hub.find_children("*", "Button", true, false):
		if b.text == "Classes":
			b.pressed.emit()
			break
	for i in 20:
		await process_frame
	await _shot("res://docs/shots/round35_classes.png")
	quit(0)

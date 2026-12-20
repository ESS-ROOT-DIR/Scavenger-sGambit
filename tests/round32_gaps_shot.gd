extends SceneTree
## Round thirty-two eyes: homestead panel portrait
## and pencil, Play match selection, Acts class
## selection. Phone aspect 1280x720.
## xvfb-run godot --resolution 1280x720 -s tests/round32_gaps_shot.gd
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
	await _shot("res://docs/shots/round32_home.png")
	hub.queue_free()
	await process_frame
	var matches = load(
		"res://game/matches.tscn").instantiate()
	root.add_child(matches)
	for i in 20:
		await process_frame
	await _shot("res://docs/shots/round32_play.png")
	for b in matches.find_children("*", "Button",
			true, false):
		if b.text == "Acts":
			b.pressed.emit()
			break
	for i in 20:
		await process_frame
	await _shot("res://docs/shots/round32_classes.png")
	quit(0)

extends SceneTree
## Round forty-nine eyes: title vine+gem border,
## centered menu, Continue prominent, compliance
## footer, privacy overlay.
## xvfb-run godot --resolution 2400x1080 -s tests/round49_gaps_shot.gd
func _shot(path: String) -> void:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("SHOT ", path)

func _init() -> void:
	root.size = Vector2i(2400, 1080)
	var title = load("res://game/title.tscn").instantiate()
	root.add_child(title)
	for i in 15:
		await process_frame
	await _shot("res://docs/shots/round49_title.png")
	var privacy: Button = title.find_child(
		"PrivacyButton", true, false)
	privacy.pressed.emit()
	await _shot("res://docs/shots/round49_privacy.png")
	quit()

extends SceneTree
## Round one hundred twenty-nine eyes: Dev News
## beside Credits, build number bottom right, and
## the open Dev News panel.
## xvfb-run godot --resolution 2400x1080 \
##   -s tests/round129_dev_news_shot.gd
func _init() -> void:
	root.size = Vector2i(2400, 1080)
	var title = load("res://game/title.tscn") \
		.instantiate()
	root.add_child(title)
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	var out := "res://docs/shots/round129_title.png"
	root.get_texture().get_image().save_png(out)
	print("SHOT ", out)
	var button: Button = title.find_child(
		"DevNewsButton", true, false)
	button.pressed.emit()
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	out = "res://docs/shots/round129_dev_news.png"
	root.get_texture().get_image().save_png(out)
	print("SHOT ", out)
	quit()

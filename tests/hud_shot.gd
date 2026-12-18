extends SceneTree
func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	for i in 180:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://tests/shots/hud_atlas.png")
	print("HUD SHOT ", img.get_size())
	quit(0)

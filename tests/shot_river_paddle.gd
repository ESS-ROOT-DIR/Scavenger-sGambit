extends SceneTree
func shot(path: String, out: String) -> void:
	var scene = load(path).new()
	root.add_child(scene)
	await process_frame
	scene.demo_stage()
	for i in 12:
		await process_frame
	root.get_texture().get_image().save_png(out)
	scene.queue_free()
	await process_frame
func _init() -> void:
	root.size = Vector2i(1280, 720)
	await shot("res://game/river_crossing_scene.gd",
		"/tmp/river.png")
	await shot("res://game/paddle_duel_scene.gd",
		"/tmp/paddle.png")
	print("SHOT river paddle")
	quit(0)

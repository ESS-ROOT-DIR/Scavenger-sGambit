extends SceneTree
func _init() -> void:
	root.size = Vector2i(1280, 720)
	for pair in [["formation_strike_scene", "formation"],
			["rockfall_blaster_scene", "rockfall"]]:
		var scene = load("res://game/" + pair[0] + ".gd").new()
		root.add_child(scene)
		await process_frame
		scene.demo_stage()
		for i in 12:
			await process_frame
		root.get_texture().get_image().save_png(
			"/tmp/" + pair[1] + ".png")
		print("SHOT ", pair[1])
		scene.queue_free()
		await process_frame
	quit(0)

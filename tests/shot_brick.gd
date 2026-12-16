extends SceneTree
const BrickScene := preload("res://game/brick_paddle_scene.gd")
func _init() -> void:
	root.size = Vector2i(1280, 720)
	var scene = BrickScene.new()
	root.add_child(scene)
	await process_frame
	scene.demo_stage()
	for i in 12:
		await process_frame
	root.get_texture().get_image().save_png("/tmp/brick.png")
	print("SHOT brick")
	quit(0)

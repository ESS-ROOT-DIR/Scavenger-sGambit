extends SceneTree
const Scene := preload("res://game/stack_chef_scene.gd")
func _init() -> void:
	root.size = Vector2i(1280, 720)
	var scene = Scene.new()
	root.add_child(scene)
	await process_frame
	scene.demo_stage()
	for i in 12:
		await process_frame
	root.get_texture().get_image().save_png("/tmp/stack.png")
	print("SHOT stack")
	quit(0)

extends SceneTree
## Screenshot tool: stage the flagship, save a PNG, quit.
## Run under Xvfb (not --headless):
##   xvfb-run godot --resolution 1280x720 -s tests/shot_bubble.gd
func _init() -> void:
	var scene = load("res://game/bubble_trappers_scene.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	scene.demo_stage()
	for i in 20:
		await process_frame
	var img := root.get_texture().get_image()
	var path := OS.get_environment("SHOT_PATH")
	if path.is_empty():
		path = "/tmp/bubble_trappers.png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_size())
	quit(0)

extends SceneTree
## Screenshot verify: boot main scene, start run, capture frame.
## Run under xvfb: xvfb-run godot --resolution 1280x720 -s tests/art_shot.gd -- --texture-quality=ultra

func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main._start_run("shield")
	for i in 90:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("/tmp/art_shot.png")
	print("SHOT saved ", img.get_size())
	quit(0)

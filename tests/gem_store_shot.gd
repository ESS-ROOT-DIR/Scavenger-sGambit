extends SceneTree
## Gem Store screenshot, phone aspect:
## xvfb-run godot --resolution 1280x720 -s tests/gem_store_shot.gd
func _init() -> void:
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	for i in 15:
		await process_frame
	hub._toggle_gem_store()
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/gem_store.png")
	print("GEM STORE saved ", img.get_size())
	quit(0)

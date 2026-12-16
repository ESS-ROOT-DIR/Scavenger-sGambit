extends SceneTree
const Loading := preload("res://game/cartridge_loading.gd")
func _init() -> void:
	var screen = Loading.new()
	root.add_child(screen)
	await process_frame
	screen.play()
	for i in 10:
		await process_frame
	var img := root.get_texture().get_image()
	img.save_png("/tmp/loading_image.png")
	screen.skip()
	for i in 90:
		await process_frame
	img = root.get_texture().get_image()
	img.save_png("/tmp/loading_video.png")
	print("SHOT loading stages")
	quit(0)

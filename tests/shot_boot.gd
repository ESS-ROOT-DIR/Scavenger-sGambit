extends SceneTree
## Screenshot tool: ESS ROOT boot ident mid-animation.
##   xvfb-run godot --resolution 1280x720 -s tests/shot_boot.gd
const Boot := preload("res://game/ess_root_boot.gd")
func _init() -> void:
	var boot = Boot.new()
	root.add_child(boot)
	await process_frame
	boot.stage(1.7)
	for i in 10:
		await process_frame
	var img := root.get_texture().get_image()
	var path := OS.get_environment("SHOT_PATH")
	if path.is_empty():
		path = "/tmp/ess_root_boot.png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_size())
	quit(0)

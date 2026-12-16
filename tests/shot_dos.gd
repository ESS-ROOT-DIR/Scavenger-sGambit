extends SceneTree
## Screenshot tool: farm PC DOS terminal, save PNG, quit.
##   xvfb-run godot --resolution 1280x720 -s tests/shot_dos.gd
func _init() -> void:
	var scene = load("res://game/farm_pc.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	scene.owned_ids = ["bubble_trappers", "serpent_trail", "pond_hopper"]
	scene.free_play = false
	scene.acquired = true
	scene.open_terminal()
	var terminal = scene.get_node("PcOverlay/PcTerminal")
	terminal._time = 4.4
	for i in 10:
		await process_frame
	var img := root.get_texture().get_image()
	var path := OS.get_environment("SHOT_PATH")
	if path.is_empty():
		path = "/tmp/dos_terminal.png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_size())
	quit(0)

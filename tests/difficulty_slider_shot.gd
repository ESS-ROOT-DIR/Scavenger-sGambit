extends SceneTree
## Difficulty slider eyes-on: Matches menu, Normal and
## Nightmare end labels only.
## xvfb-run godot --resolution 1280x720 -s tests/difficulty_slider_shot.gd
func _init() -> void:
	var matches = load("res://game/matches.tscn").instantiate()
	root.add_child(matches)
	for i in 8:
		await process_frame
	matches._show_menu()
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/difficulty_slider.png")
	print("DIFFICULTY SLIDER SHOT saved")
	quit(0)

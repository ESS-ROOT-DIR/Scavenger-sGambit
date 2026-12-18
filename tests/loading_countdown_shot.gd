extends SceneTree
## Loading cover eyes-on: gold countdown dead center, 96px.
## xvfb-run godot --resolution 1280x720 -s tests/loading_countdown_shot.gd
func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	main._loading_timer_label.text = "5"
	for i in 10:
		await process_frame
		# Hold the staged transition so the cover stays up for the shot.
		main._transition_left = 5.0
		main._loading_timer_label.text = "5"
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/loading_countdown.png")
	print("LOADING COUNTDOWN SHOT ", img.get_size(), " label rect ", main._loading_timer_label.get_global_rect())
	quit(0)

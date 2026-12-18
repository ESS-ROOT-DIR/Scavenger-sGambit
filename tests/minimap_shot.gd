extends SceneTree
## Minimap eyes-on: round borderless, player center, turned camera.
## xvfb-run godot --resolution 1280x720 -s tests/minimap_shot.gd
func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	for i in 600:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
	main._started = true
	main._revealed = true
	if main._loading_overlay: main._loading_overlay.visible = false
	if main._panel: main._panel.visible = false
	main._player.global_position = main._terrain.ground_position(10.0, 14.0, 0.2)
	# Scatter rivals/beasts around so dots read on the round map.
	var spots := [Vector2(18, 2), Vector2(2, 6), Vector2(24, 26), Vector2(-6, 30)]
	for i in mini(spots.size(), main._rivals.size()):
		main._rivals[i].global_position = main._terrain.ground_position(spots[i].x, spots[i].y, 0.2)
	for i in 60:
		await process_frame
		main._cam_yaw = -0.7
		main._cam_pitch = 0.42
		main._cam_dist = 9.0
		main._started = true
		main._revealed = true
		if main._minimap: main._minimap.queue_redraw()
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/minimap_round.png")
	var crop := img.get_region(Rect2i(1030, 0, 250, 220))
	crop.resize(500, 440, Image.INTERPOLATE_NEAREST)
	crop.save_png("res://docs/shots/minimap_round_crop.png")
	print("MINIMAP SHOT ", img.get_size())
	quit()

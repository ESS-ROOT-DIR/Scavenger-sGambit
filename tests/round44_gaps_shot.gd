extends SceneTree
## Round forty-four eyes: minimap disposition dots
## (neutral amber, friendly green, enemy red).
## xvfb-run godot --resolution 1280x720 -s tests/round44_gaps_shot.gd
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
	var spots := [Vector2(16, 6), Vector2(4, 6), Vector2(16, 22)]
	var disps := ["neutral", "friendly", "enemy"]
	for i in mini(spots.size(), main._rivals.size()):
		var rival = main._rivals[i]
		rival.global_position = main._terrain.ground_position(spots[i].x, spots[i].y, 0.2)
		main._rival_entry(main._rival_name_of(rival))["disposition"] = disps[i]
		if rival.brain: rival.brain.enabled = false
		rival.set_physics_process(false)
	for i in 60:
		await process_frame
		for j in mini(spots.size(), main._rivals.size()):
			main._rivals[j].global_position = main._terrain.ground_position(spots[j].x, spots[j].y, 0.2)
		main._cam_yaw = 0.0
		main._cam_pitch = 0.42
		main._cam_dist = 9.0
		main._started = true
		main._revealed = true
		if main._minimap: main._minimap.queue_redraw()
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/round44_minimap.png")
	var crop := img.get_region(Rect2i(1030, 0, 250, 220))
	crop.resize(750, 660, Image.INTERPOLATE_NEAREST)
	crop.save_png("res://docs/shots/round44_minimap_crop.png")
	print("ROUND44 SHOT ", img.get_size())
	quit()

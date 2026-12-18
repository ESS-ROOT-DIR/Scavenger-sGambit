extends SceneTree
## Lilith stealth eyes-on: faded player beside opaque rival.
## xvfb-run godot --resolution 1280x720 -s tests/lilith_stealth_shot.gd
func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("phantom")
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
	main._started = true
	main._revealed = true
	main._run_over = false
	var base: Vector3 = main._player.global_position
	var rival: Node3D = main._rivals[0]
	rival.global_position = main._terrain.ground_position(base.x + 2.4, base.z - 0.5, 0.1)
	if rival.brain: rival.brain.enabled = false
	for c in main._creatures:
		if c.brain: c.brain.enabled = false
	for r in main._rivals:
		if r.brain: r.brain.enabled = false
	rival.visible = true
	main._player.facing_yaw = 0.0
	main._cam_yaw = 0.0
	main._cam_dist = 8.0
	main._enter_player_stealth()
	if main._loading_overlay: main._loading_overlay.visible = false
	if main._panel: main._panel.visible = false
	for i in 30:
		await process_frame
		main._cam_yaw = 0.0
		main._cam_dist = 8.0
		main._revealed = true
		main._started = true
		main._apply_player_stealth_visual()
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/lilith_stealth.png")
	var stack: Array = [main._player]
	var vals: Array = []
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is GeometryInstance3D: vals.append(n.transparency)
		for c in n.get_children(): stack.append(c)
	print("TRANSPARENCY ", vals.slice(0, 12), " count=", vals.size())
	print("LILITH SHOT ", img.get_size(), " stealthed=", main._player_stealthed(), " visible=", main._player.visible)
	quit(0)

extends SceneTree
## Round eleven eyes-on: Iron Bomb splash burst over a
## rival cluster (SG1-130). Burst particles are the
## splash visual; firecracker has none by ruling.
## xvfb-run godot --resolution 1280x720 -s tests/round11_bomb_splash_shot.gd
const Projectile := preload("res://addons/combat/projectile.gd")
func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("bomber")
	for i in 600:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	main._started = true
	main._revealed = true
	if main._loading_overlay:
		main._loading_overlay.visible = false
	if main._panel:
		main._panel.visible = false
	var center: Vector3 = main._terrain.ground_position(
		0.0, -6.0, 0.2)
	main._player.global_position = main._terrain \
		.ground_position(0.0, 6.0, 0.2)
	var shown := 0
	for rival in main._rivals:
		if shown < 3:
			rival.global_position = center + Vector3(
				float(shown - 1) * 1.6, 0.2, 0.0)
			rival.visible = true
			shown += 1
		else:
			rival.global_position = Vector3(-40, 2, -40)
			rival.visible = false
	for creature in main._creatures:
		creature.global_position = Vector3(40, 2, -40)
		creature.visible = false
	for i in 60:
		await process_frame
		var idx := 0
		for rival in main._rivals:
			if idx < 3:
				rival.global_position = center + Vector3(
					float(idx - 1) * 1.6, 0.2, 0.0)
				rival.visible = true
			idx += 1
		main._player.global_position = main._terrain \
			.ground_position(0.0, 4.0, 0.2)
		main._cam_yaw = 0.0
		main._cam_pitch = 0.5
		main._cam_dist = 10.0
		main._started = true
		main._revealed = true
	# Fire the real splash at the cluster center.
	var shot: Node3D = Projectile.new()
	root.add_child(shot)
	shot.global_position = center + Vector3(0, 1.0, 0)
	shot.setup(load("res://data/weapons/bomb.tres"),
		Vector3.FORWARD, main._player, "player", 1.0, 0.0)
	shot._splash(center + Vector3(0, 0.8, 0), null,
		6.0, 2.5, false)
	for i in 2:
		await process_frame
		main._cam_yaw = 0.0
		main._cam_pitch = 0.5
		main._cam_dist = 10.0
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/round11_bomb_splash.png")
	print("ROUND11 SHOT ", img.get_size(),
		" rivals_shown=", shown)
	quit(0)

extends SceneTree
## Round seventy eyes: Pip ground follow uphill,
## upright, feet on terrain. Sequence of three.
## xvfb-run godot --resolution 1600x720 -s tests/round70_gaps_shot.gd
func _init() -> void:
	root.size = Vector2i(1600, 720)
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.drafted_relics = []
	main._meta.kept_relic = {}
	main._meta.class_relics = {}
	if "companion" not in main._meta.unlocks:
		main._meta.unlocks.append("companion")
	main._meta.companion_choice = "pet"
	main._reset_run(false)
	main._transition_stage = -1
	main._transition_left = 0.0
	main.build_act(2)
	main._started = true
	main._revealed = true
	main._panel.visible = false
	main._panel_id = ""
	paused = false
	for i in 30:
		await physics_frame
	main._cam_dist = 6.0
	main._cam_pitch = 0.35
	main._cam_yaw += 2.2
	var start := Vector3(8.0, 0, 8.0)
	start.y = main._terrain.height_at(start.x, start.z)
	main._player.global_position = start
	for i in 30:
		await physics_frame
	var fwd := Vector3(-sin(main._cam_yaw), 0,
		-cos(main._cam_yaw)).normalized()
	for shot in 3:
		# Step the owner uphill; Pip chases on the
		# ground between shots.
		for step in 24:
			var p: Vector3 = \
				main._player.global_position \
				+ fwd * 0.12
			p.y = main._terrain.height_at(p.x, p.z)
			main._player.global_position = p
			await physics_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(
			"res://docs/shots/round70_pip_%d.png"
			% shot)
		var pip: Node3D = main._orbitals[0] \
			if not main._orbitals.is_empty() else null
		print("SHOT round70 ", shot, " pip=",
			pip.global_position if pip else "none",
			" rot=", pip.rotation if pip else "",
			" ground=", main._terrain.height_at(
				pip.global_position.x,
				pip.global_position.z) if pip else -99)
	quit()

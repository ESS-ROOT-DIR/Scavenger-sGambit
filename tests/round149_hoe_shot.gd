extends SceneTree
## Round one hundred forty-nine eyes: hoe stroke
## sequence side-on beside the bed (windup, mid-down,
## impact, drag, recovery) and game camera standing
## on the bed like Micheal's screenshot (mid-down,
## impact, drag). Feet planted, shaft clear of body.
## xvfb-run godot --resolution 1600x900 -s tests/round149_hoe_shot.gd
func _stage(farm, phase: float) -> void:
	var t: float = 1.6 * phase
	farm.tend_start_unix = \
		Time.get_unix_time_from_system() - t
	farm.tend_t = t
	farm.player.velocity = Vector3.ZERO
	farm._update_tend(0.016)

func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := "res://docs/shots/round149_hoe_%s.png" % name
	img.save_png(path)
	print("HOE SHOT saved ", path, " ", img.get_size())

func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	farm.phase = "day"
	farm.weather = "clear"
	for i in 8:
		await process_frame
	while farm.meta.farm_plots.size() < 1:
		farm.meta.farm_plots.append({"state": "empty"})
	farm.meta.farm_plots[0] = {"state": "empty"}
	farm._refresh_crops()
	if farm.ui != null:
		farm.ui.visible = false
	# Beside the bed, side camera: chop reads profile.
	farm.player.position = farm.plot_pos[0] \
		+ Vector3(0, 0.02, 1.55)
	farm.player.velocity = Vector3.ZERO
	farm._start_tend(0)
	farm.set_process(false)
	farm.player.set_process(false)
	var limb = farm.player.get_node_or_null("LimbAnim")
	if limb: limb.set_process(false)
	var side_phases := [[0.18, "side_windup"],
		[0.38, "side_mid"], [0.46, "side_impact"],
		[0.68, "side_drag"], [0.92, "side_recover"]]
	for entry in side_phases:
		for i in 5:
			farm.player.position = farm.plot_pos[0] \
				+ Vector3(0, 0.02, 1.55)
			_stage(farm, float(entry[0]))
			farm.cam.position = farm.player.position \
				+ Vector3(3.4, 1.55, 0.35)
			farm.cam.look_at(farm.player.position
				+ Vector3(0, 0.75, -0.45))
			await process_frame
		await _snap(str(entry[1]))
	# Bed edge, game camera behind and above, the
	# angle Micheal's screenshot came from: front
	# foot steps on the bed, back foot on grass.
	farm.player.position = farm.plot_pos[0] \
		+ Vector3(0, 0.02, 0.95)
	farm._start_tend(0)
	var yaw: float = farm.player.facing_yaw
	var facing := Vector3(-sin(yaw), 0, -cos(yaw))
	var side := Vector3(cos(yaw), 0, -sin(yaw))
	var game_phases := [[0.38, "game_mid"],
		[0.46, "game_impact"], [0.68, "game_drag"]]
	for entry in game_phases:
		for i in 5:
			farm.player.position = farm.plot_pos[0] \
				+ Vector3(0, 0.02, 0.95)
			_stage(farm, float(entry[0]))
			farm.cam.position = farm.player.position \
				- facing * 2.6 + side * 1.9 \
				+ Vector3(0, 2.2, 0)
			farm.cam.look_at(farm.player.position
				+ facing * 0.45 + Vector3(0, 0.65, 0))
			await process_frame
		await _snap(str(entry[1]))
	quit(0)

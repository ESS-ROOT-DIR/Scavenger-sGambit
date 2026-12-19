extends SceneTree
## Hoe tend eyes-on (Micheal 2026-12-19 sexy): four
## phases of the chop cycle in profile at phone aspect:
## lift, bite, drag, recover.
## xvfb-run godot --resolution 2400x1080 -s tests/hoe_shot.gd
func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	farm.phase = "day"
	farm.weather = "clear"
	for i in 8:
		await process_frame
	while farm.meta.farm_plots.size() < 1:
		farm.meta.farm_plots.append({"state": "empty"})
	farm.meta.farm_plots[0] = {"state": "watered",
		"watered": true, "seed_kind": "herb"}
	farm._refresh_crops()
	farm.player.position = farm.plot_pos[0] \
		+ Vector3(0, 0.15, 1.75)
	farm.player.velocity = Vector3.ZERO
	farm.cam_yaw = PI / 2.0 # profile: chop reads side-on
	farm.cam_dist = 5.0
	farm._start_tend(0)
	# Freeze clocks for true-phase eyes: manual apply only.
	farm.set_process(false)
	farm.player.set_process(false)
	var limb = farm.player.get_node_or_null("LimbAnim")
	if limb: limb.set_process(false)
	var phases := [[0.30, "lift"], [0.46, "bite"],
		[0.68, "drag"], [0.92, "recover"]]
	for entry in phases:
		var t: float = 1.6 * float(entry[0])
		for i in 5:
			# Stage the clock each frame: tend reads wall
			# time, farm _process would run it forward.
			farm.tend_start_unix = \
				Time.get_unix_time_from_system() - t
			farm.tend_t = t
			farm.player.position = farm.plot_pos[0] \
				+ Vector3(0, 0.15, 1.75)
			farm.player.velocity = Vector3.ZERO
			farm._update_tend(0.016)
			farm.cam.position = farm.player.position \
				+ Vector3(-4.6, 2.1, 0.6)
			farm.cam.look_at(farm.player.position
				+ Vector3(0, 0.9, -0.5))
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var path := "res://docs/shots/hoe_tend_%s.png" \
			% str(entry[1])
		img.save_png(path)
		print("HOE SHOT saved ", path, " ", img.get_size())
	quit(0)

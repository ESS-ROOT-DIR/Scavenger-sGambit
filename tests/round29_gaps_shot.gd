extends SceneTree
## Round twenty-nine eyes (Micheal awake feedback):
## farm greyed rows, hoe turned body hands on
## handle four phases, driveway touching road
## border, home homestead buttons + portrait edit,
## play shard shop + difficulty, acts classes.
## Phone aspect 1280x720.
## xvfb-run godot --resolution 1280x720 -s tests/round29_gaps_shot.gd

func _shot(path: String) -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(path)
	print("SHOT ", path, " ", img.get_size())
	return img

func _init() -> void:
	root.size = Vector2i(1280, 720)

	# Home: homestead panel buttons + portrait edit.
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	for i in 15:
		await process_frame
	await _shot("res://docs/shots/round29_home.png")
	hub.queue_free()
	await process_frame

	# Play + Acts.
	var matches = load(
		"res://game/matches.tscn").instantiate()
	root.add_child(matches)
	for i in 15:
		await process_frame
	await _shot("res://docs/shots/round29_play.png")
	matches._show_classes(false)
	for i in 15:
		await process_frame
	await _shot("res://docs/shots/round29_acts.png")
	matches.queue_free()
	await process_frame

	# Farm: greyed shop rows, driveway, hoe.
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	farm.phase = "day"
	farm.weather = "clear"
	for i in 10:
		await process_frame
	farm.meta.gold = 60
	farm.meta.shards = 0
	farm.meta.embers = 0
	farm.meta.best_act = 1
	farm.meta.victories = 0
	farm._show_bag("shop", true)
	for i in 10:
		await process_frame
	await _shot("res://docs/shots/round29_farm_grey.png")
	farm.bag_panel.visible = false

	# Driveway junction from above: dirt touches the
	# paved border, none of it in the highway.
	farm.set_process(false)
	farm.player.set_process(false)
	for i in 5:
		farm.cam.position = Vector3(0, 17, 40)
		farm.cam.look_at(Vector3(0, 0, 19))
		await process_frame
	await _shot("res://docs/shots/round29_driveway.png")

	# Hoe montage: lift, bite, drag, recover.
	while farm.meta.farm_plots.size() < 1:
		farm.meta.farm_plots.append({"state": "empty"})
	farm.meta.farm_plots[0] = {"state": "watered",
		"watered": true, "seed_kind": "herb"}
	farm._refresh_crops()
	farm.player.position = farm.plot_pos[0] \
		+ Vector3(0, 0.15, 1.75)
	farm.player.velocity = Vector3.ZERO
	farm._start_tend(0)
	var limb = farm.player.get_node_or_null("LimbAnim")
	if limb:
		limb.set_process(false)
	var montage := Image.create(1280, 720, false,
		Image.FORMAT_RGBA8)
	var phases := [0.30, 0.46, 0.68, 0.92]
	for idx in phases.size():
		var t: float = 1.6 * float(phases[idx])
		for i in 5:
			farm.tend_start_unix = \
				Time.get_unix_time_from_system() - t
			farm.tend_t = t
			farm.player.position = farm.plot_pos[0] \
				+ Vector3(0, 0.15, 1.75)
			farm.player.velocity = Vector3.ZERO
			farm._update_tend(0.016)
			# Three-quarter profile: turned body and
			# both hands on the handle must read.
			farm.cam.position = farm.player.position \
				+ Vector3(-2.1, 1.45, 1.65)
			farm.cam.look_at(farm.player.position
				+ Vector3(0.1, 0.8, -0.45))
			await process_frame
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		frame.resize(640, 360)
		montage.blit_rect(frame,
			Rect2i(0, 0, 640, 360),
			Vector2i((idx % 2) * 640, (idx / 2) * 360))
	montage.save_png("res://docs/shots/round29_hoe.png")
	print("SHOT res://docs/shots/round29_hoe.png ",
		montage.get_size())
	quit(0)

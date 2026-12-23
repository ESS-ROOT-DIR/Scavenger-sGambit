extends SceneTree
## Round 147 eyes: Wisp shield overlay on the
## player HP bar at full HP 10%, full HP 20%,
## 90% HP 20%, 60% HP 20%, enlarged nearest.
## xvfb-run godot --resolution 1280x720 \
##   -s tests/round147_wisp_overlay_shot.gd
## Optional user arg: -- --out=/tmp/before.png
## Default saves docs/shots/round147_wisp_overlay.png

func _capture() -> Image:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var crop := img.get_region(Rect2i(55, 30, 300, 75))
	crop.resize(1200, 300, Image.INTERPOLATE_NEAREST)
	return crop

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var out_path := "res://docs/shots/round147_wisp_overlay.png"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_path = arg.trim_prefix("--out=")
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	for i in 30:
		await process_frame
	main._started = true
	main._revealed = true
	main._run_over = false
	main._class_id = "shield"
	main._level = 7
	main._max_health = 220.0
	main._player_health.max_health = 220.0
	main._player_health.health = 220.0
	main._health = 220.0
	main._player_health.reset_bubbles_act_clean()
	if main._panel:
		main._panel.visible = false
	var crops: Array = []
	# Full HP, one Wisp stack: overlay over red.
	main._player_health.grant_bubble_capped(
		22.0, 44.0, "wisp")
	main._update_phase(true, 0.0)
	crops.append(await _capture())
	# Full HP, two stacks: 20% cap.
	main._player_health.grant_bubble_capped(
		22.0, 44.0, "wisp")
	main._update_phase(true, 0.0)
	crops.append(await _capture())
	# 90% HP: overlay crosses the fill edge.
	main._player_health.health = 198.0
	main._health = 198.0
	main._update_phase(true, 0.0)
	crops.append(await _capture())
	# 60% HP: overlay over the empty track.
	main._player_health.health = 132.0
	main._health = 132.0
	main._update_phase(true, 0.0)
	crops.append(await _capture())
	var sheet := Image.create(1200, 1200, false,
		Image.FORMAT_RGBA8)
	sheet.fill(Color(0.03, 0.03, 0.05, 1.0))
	for i in crops.size():
		sheet.blit_rect(crops[i],
			Rect2i(0, 0, 1200, 300),
			Vector2i(0, i * 300))
	sheet.save_png(out_path)
	print("ROUND147 WISP OVERLAY SHOT ", out_path,
		" ", sheet.get_size())
	quit(0)

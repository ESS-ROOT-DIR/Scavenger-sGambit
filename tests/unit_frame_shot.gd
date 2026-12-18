extends SceneTree
func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	for i in 30:
		await process_frame
	main._started = true
	main._revealed = true
	main._class_id = "shield"
	main._level = 4
	main._xp = 12
	main._player_health.max_health = 100.0
	main._player_health.health = 72.0
	main._max_health = 100.0
	main._health = 72.0
	if main._panel:
		main._panel.visible = false
	main._update_phase(true)
	for i in 10:
		await process_frame
	main._update_phase(true)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/wow_unit_frame.png")
	var crop := img.get_region(Rect2i(0, 20, 380, 150))
	crop.resize(1140, 450, Image.INTERPOLATE_NEAREST)
	crop.save_png("res://docs/shots/player_level_badge.png")
	print("UNIT FRAME SHOT ", img.get_size())
	quit(0)

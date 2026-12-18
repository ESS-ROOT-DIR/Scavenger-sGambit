extends SceneTree
## Bubble overlay eyes-on: Hyperion at 72 HP with a flash
## bubble on the unit frame, icy cyan growing right to left.
func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	for i in 30:
		await process_frame
	main._started = true
	main._revealed = true
	main._class_id = "starfall"
	main._level = 5
	main._xp = 12
	main._player_health.max_health = 100.0
	main._player_health.health = 72.0
	main._max_health = 100.0
	main._health = 72.0
	main._player_health.shield = 0.0
	main._player_health.add_bubble_no_regen(35.0)
	if main._panel:
		main._panel.visible = false
	main._update_phase(true)
	for i in 10:
		await process_frame
	main._update_phase(true)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var crop := img.get_region(Rect2i(0, 20, 380, 150))
	crop.resize(1140, 450, Image.INTERPOLATE_NEAREST)
	crop.save_png("res://docs/shots/bubble_overlay.png")
	print("BUBBLE OVERLAY SHOT ", img.get_size())
	quit(0)

extends SceneTree
## Wallet panels eyes-on (Micheal 2026-12-19): premium and
## Soul Shards in their own fancy panels, match top right.
## xvfb-run godot --resolution 2400x1080 -s tests/gem_shot.gd
func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	for i in 600:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	main._meta.gems = 42
	main._meta.shards = 1234
	main._started = true
	main._revealed = true
	if main._loading_overlay:
		main._loading_overlay.visible = false
	if main._panel:
		main._panel.visible = false
	for i in 30:
		await process_frame
		main._revealed = true
		main._started = true
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://tests/shots/gem_hud_pickup.png")
	img.save_png("res://docs/shots/wallet_panels.png")
	print("SHOT gem_box visible=", main._gem_box.visible,
		" pos=", main._gem_box.position, " minimap=", main._minimap.position)
	quit(0)

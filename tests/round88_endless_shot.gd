extends SceneTree
## Round eighty-eight eyes: Endless center, safe
## ring, three shrine turrets, then the center shop.
## Synchronous build; the staged transition build is
## too slow under llvmpipe for a screenshot.
## xvfb-run godot --resolution 1600x900 -s tests/round88_endless_shot.gd
func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	main._endless = true
	main._meta.endless_turrets_unlocked = true
	main._meta.endless_fireworks_unlocked = true
	main._meta.gems = 600
	main._meta.shards = 900
	main.act = 3
	print("SHOT building")
	main.build_act(3)
	print("SHOT built rivals=", main._rivals.size(),
		" creatures=", main._creatures.size())
	main._started = true
	main._revealed = true
	main._run_over = false
	main._transition_stage = -1
	main._panel.visible = false
	main._panel_id = ""
	if main._loading_overlay:
		main._loading_overlay.visible = false
	main._player.global_position = \
		main._terrain.ground_position(0, 13.0, 0.2)
	main._player.velocity = Vector3.ZERO
	main._cam_yaw = PI
	main._cam_pitch = 0.55
	main._cam_dist = 16.0
	main._ensure_endless_turrets()
	main._tick_endless(0.016)
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round88_endless_center.png")
	print("SHOT docs/shots/round88_endless_center.png turrets=",
		main._endless_turrets.size(),
		" day=", main._endless_day)
	main._player.global_position = \
		main._terrain.ground_position(0, 8.0, 0.2)
	main._toggle_use_panel()
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round88_endless_shop.png")
	print("SHOT docs/shots/round88_endless_shop.png panel=",
		main._panel_id)
	quit(0)

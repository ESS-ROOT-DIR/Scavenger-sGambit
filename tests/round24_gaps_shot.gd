extends SceneTree
## Round twenty-four eyes: loading cover at phone
## aspect, countdown visible, no HUD/minimap/player/
## hotbar/touch leakage while the player freezes.
## xvfb-run godot --resolution 1280x720 -s tests/round24_gaps_shot.gd
func _init() -> void:
	root.size = Vector2i(1280, 720)
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round24_gaps.png")
	print("SHOT round24 stage=", main._transition_stage,
		" left=", main._transition_left,
		" cover=", main._loading_overlay.visible,
		" player_mode=", main._player.process_mode)
	quit(0)

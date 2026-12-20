extends SceneTree
## Round twenty-six eyes: relic draft fully revealed,
## cards readable before any tap can choose. Phone aspect.
## xvfb-run godot --resolution 1280x720 -s tests/round26_gaps_shot.gd
func _init() -> void:
	root.size = Vector2i(1280, 720)
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	for i in 10:
		await physics_frame
	main._show_relic_screen(func() -> void: pass)
	for i in 90:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round26_gaps.png")
	print("SHOT round26 revealed=",
		main._relic_reveal.all_revealed(),
		" panel=", main._panel_id)
	quit(0)

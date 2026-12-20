extends SceneTree
## Round twenty-eight eyes: store panel scrolled deep
## with a toast over it. Toast must render above the
## panel, scroll must hold its rows. Phone aspect.
## xvfb-run godot --resolution 1280x720 -s tests/round28_gaps_shot.gd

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
	main._toggle_use_panel()
	for i in 10:
		await process_frame
	main._panel_scroll.scroll_vertical = 120
	# Toggle-twice refresh, the spend path.
	main._toggle_use_panel()
	main._toggle_use_panel()
	for i in 10:
		await process_frame
	main._show_toast("Forged: Round Twenty-Eight Check")
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round28_gaps.png")
	print("SHOT round28 panel=", main._panel_id,
		" scroll=", main._panel_scroll.scroll_vertical,
		" toast_index=", main._toast_label.get_index(),
		" panel_index=", main._panel.get_index())
	quit(0)

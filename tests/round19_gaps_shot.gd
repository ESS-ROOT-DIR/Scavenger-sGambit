extends SceneTree
## Round nineteen eyes: Atlas L10 skills panel with a
## passive detail open, scrollbar gutter reserved so
## rows do not reflow, phone aspect.
## xvfb-run godot --resolution 1280x720 -s tests/round19_gaps_shot.gd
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
	main._level = 10
	main._toggle_skill_panel()
	await process_frame
	# Tap the last passive row so detail expands.
	var buttons: Array = []
	for child in main._panel_box.get_children():
		if child is Button:
			buttons.append(child)
	if buttons.size() > 2:
		buttons[buttons.size() - 2].pressed.emit()
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round19_gaps.png")
	print("SHOT round19 buttons=", buttons.size())
	quit(0)

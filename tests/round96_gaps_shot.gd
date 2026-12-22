extends SceneTree
## Round ninety-six eyes: Vulcan L9 skills panel with
## Living Fuse detail open (back reflect text readable).
## xvfb-run godot --resolution 1280x720 -s tests/round96_gaps_shot.gd
func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	for i in 12:
		await process_frame
	main._meta.difficulty = 0
	main._meta.drafted_relics = []
	main._meta.class_relics = {}
	main._meta.kept_relic = {}
	main._meta.kept_relics_by_class = {}
	main._reset_run(false)
	main._start_run("bomber")
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
	main._level = 9
	main._recompute_stats(true)
	main._toggle_skill_panel()
	var rows: Array = []
	for child in main._panel_box.get_children():
		if child is Button and child.text.begins_with("Lv"):
			rows.append(child)
	if rows.size() == 9:
		rows[7].pressed.emit() # Lv9 Living Fuse
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round96_vulcan_living_fuse.png")
	print("ROUND96 SHOT saved rows=", rows.size(),
		" back_reflect=", main._player_health.back_reflect)
	quit(0)

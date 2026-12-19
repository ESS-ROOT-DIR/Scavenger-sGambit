extends SceneTree
## Passive table eyes-on: Atlas L10 skills panel, nine
## named rows, Mountain's Blood detail tapped open.
## xvfb-run godot --resolution 1280x720 -s tests/passive_table_shot.gd
func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	for i in 12:
		await process_frame
	main._meta.difficulty = 0
	main._meta.kept_relics_by_class = {}
	main._reset_run(false)
	main._start_run("shield")
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
	main._level = 10
	main._recompute_stats(true)
	main._toggle_skill_panel()
	var rows: Array = []
	for child in main._panel_box.get_children():
		if child is Button and child.text.begins_with("Lv"):
			rows.append(child)
	if rows.size() == 9:
		rows[7].pressed.emit()
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/passive_table_panel.png")
	print("PASSIVE TABLE SHOT saved rows=", rows.size(), " max_hp=", main._max_health, " hp=", main._player_health.health)
	quit(0)

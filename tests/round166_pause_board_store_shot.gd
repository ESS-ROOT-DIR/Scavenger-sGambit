extends SceneTree
## Round166 eyes: pause panel (Resume/Settings/Main
## Menu only), scoreboard fixture rows, hub Gem Store
## before/after the catalog sync, phone aspect.
##   xvfb-run godot --resolution 2400x1080 \
##     -s tests/round166_pause_board_store_shot.gd
func _snap(name: String) -> void:
	for i in 15:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round166_%s.png" % name)
	print("SHOT round166 ", name)

func _init() -> void:
	root.size = Vector2i(2400, 1080)
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 0
	main._start_run("shield")
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	main._started = true
	main._revealed = true
	main._show_pause_panel()
	var pause_texts: Array = []
	for child in main._panel_box.get_children():
		if child is Button:
			pause_texts.append(child.text)
	print("ROUND166 pause buttons=", pause_texts,
		" panel=", main._panel_id)
	await _snap("pause")
	main._scoreboard = {
		"Act 1": {"rival_damage": 86.0,
			"player_damage": 412.0, "healing": 64.0,
			"rival_kills": 2, "rivals": {
				"climber": {"dealt": 188.0, "taken": 41.0,
					"kills": 1, "archetype": "climber",
					"name": "Vex", "title": "Zephyr"}}},
		"Act 3": {"rival_damage": 154.0,
			"player_damage": 621.0, "healing": 128.0,
			"rival_kills": 2, "rivals": {
				"monk": {"dealt": 244.0, "taken": 57.0,
					"kills": 1, "archetype": "monk",
					"name": "Jin", "title": "Wukong"}}}}
	main._open_panel("Run summary", "summary")
	main._add_scoreboard()
	print("ROUND166 board totals=",
		main._scoreboard_totals())
	await _snap("scoreboard")
	main.queue_free()
	for i in 5:
		await process_frame
	var hub: Node = load(
		"res://game/hub.tscn").instantiate()
	root.add_child(hub)
	for i in 20:
		await process_frame
	hub._toggle_gem_store()
	print("ROUND166 gem store visible=",
		hub._gem_store.visible)
	await _snap("gem_store")
	quit(0)

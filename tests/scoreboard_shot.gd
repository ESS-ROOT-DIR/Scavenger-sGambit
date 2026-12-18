extends SceneTree
func _init() -> void:
	root.size = Vector2i(1280, 720)
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._start_run("shield")
	main._transition_stage = -1
	main.build_act(3)
	await physics_frame
	main._transition_stage = -1
	main._started = true
	main._revealed = true
	main.act = 3
	main._stats = {"kills": 9, "crafted": 14, "farmed": 61,
		"shards": 148, "acts": 4, "gold": 220, "gems": 6}
	main._run_time = 1175.0
	main._scoreboard = {
		"Act 1": {"rival_damage": 86.0, "player_damage": 412.0,
			"healing": 64.0, "rival_kills": 2, "rivals": {
				"Vex": {"dealt": 188.0, "taken": 41.0, "kills": 1},
				"Mara": {"dealt": 142.0, "taken": 33.0, "kills": 1},
				"Koda": {"dealt": 82.0, "taken": 12.0, "kills": 0}}},
		"Act 2": {"rival_damage": 121.0, "player_damage": 538.0,
			"healing": 96.0, "rival_kills": 3, "rivals": {
				"Iris": {"dealt": 201.0, "taken": 48.0, "kills": 1},
				"Bram": {"dealt": 176.0, "taken": 44.0, "kills": 1},
				"Sable": {"dealt": 161.0, "taken": 29.0, "kills": 1}}},
		"Act 3": {"rival_damage": 154.0, "player_damage": 621.0,
			"healing": 128.0, "rival_kills": 2, "rivals": {
				"Orin": {"dealt": 244.0, "taken": 57.0, "kills": 1},
				"Vex": {"dealt": 198.0, "taken": 52.0, "kills": 1},
				"Mara": {"dealt": 179.0, "taken": 45.0, "kills": 0}}},
		"Act 4": {"rival_damage": 203.0, "player_damage": 744.0,
			"healing": 171.0, "rival_kills": 2, "rivals": {
				"Vex": {"dealt": 386.0, "taken": 112.0, "kills": 1},
				"Iris": {"dealt": 358.0, "taken": 91.0, "kills": 1}}},
	}
	main._run_over = false
	main._end_run(true)
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://docs/shots/scoreboard.png")
	print("SHOT docs/shots/scoreboard.png panel=", main._panel.visible)
	quit(0)

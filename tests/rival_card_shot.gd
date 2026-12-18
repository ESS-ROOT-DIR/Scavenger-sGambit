extends SceneTree
## Scoreboard with a rival stat card open over it.
## xvfb-run godot --resolution 1280x720 -s tests/rival_card_shot.gd
func _init() -> void:
	root.size = Vector2i(1280, 720)
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._start_run("shield")
	main._transition_stage = -1
	main._meta.difficulty = 2
	main.build_act(0)
	await physics_frame
	main._transition_stage = -1
	main._started = true
	main._revealed = true
	main.act = 1
	var entry: Dictionary = main._rival_entry("Nyx")
	entry["disposition"] = "neutral"
	entry["friendship"] = 450
	entry["met"] = true
	entry["kills_by_player"] = 3
	entry["grudge"] = 3
	entry["damage_to_player"] = 210
	entry["damage_from_player"] = 340
	entry["healing_done"] = 55
	entry["herbs"] = 12
	entry["meals"] = 2
	entry["fish_stock"] = {"koi": 1, "perch": 4}
	entry["furnace"] = true
	entry["plot_tier"] = 2
	entry["shards_banked"] = 90
	main._scoreboard = {
		"Act 1": {"rival_damage": 86.0, "player_damage": 412.0,
			"healing": 64.0, "rival_kills": 2, "rivals": {
				"phantom": {"dealt": 188.0, "taken": 41.0,
					"kills": 1, "archetype": "phantom",
					"name": "Nyx", "title": "Lilith"},
				"archer": {"dealt": 142.0, "taken": 33.0,
					"kills": 1, "archetype": "archer",
					"name": "Mara", "title": "Artemis"}}},
	}
	main._run_over = false
	main._player_dying = true
	main._end_run(false)
	await process_frame
	main._show_rival_card("phantom")
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/rival_card.png")
	print("SHOT docs/shots/rival_card.png card=",
		main._rival_card_panel != null)
	quit(0)

extends SceneTree
## Round168 eyes: skills panel and backpack craft
## panel before/after the services/skills/crafting
## catalog sync, phone aspect. Leaderboard has no
## player surface of its own (arcade filing seam),
## so its top() readout prints beside the shots.
##   xvfb-run godot --resolution 2400x1080 \
##     -s tests/round168_services_skills_crafting_shot.gd \
##     -- before
func _snap(suffix: String, what: String) -> void:
	for i in 15:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round168_%s_%s.png"
		% [what, suffix])
	print("SHOT round168 ", what, " ", suffix)

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var suffix := str(args[0]) if args.size() > 0 \
		else "after"
	root.size = Vector2i(2400, 1080)
	var board: Node = load(
		"res://addons/services/leaderboard.gd").new()
	root.add_child(board)
	await process_frame
	print("ROUND168 leaderboard top=",
		board.call("top", "round168_pin_board", 3))
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	print("ROUND168 main added")
	await process_frame
	main._meta.difficulty = 0
	main._start_run("shield")
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	main._started = true
	main._revealed = true
	main._run_over = false
	if main._panel:
		main._panel.visible = false
	main._level = 10
	main._toggle_skill_panel()
	if main._loading_overlay:
		main._loading_overlay.visible = false
	print("ROUND168 skills panel=",
		main._panel.get_global_rect())
	await _snap(suffix, "skills")
	main._panel.visible = false
	main._panel_id = ""
	main._toggle_craft_panel()
	if main._loading_overlay:
		main._loading_overlay.visible = false
	print("ROUND168 craft panel=",
		main._panel.get_global_rect())
	await _snap(suffix, "crafting")
	quit(0)

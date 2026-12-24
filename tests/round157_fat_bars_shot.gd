extends SceneTree
## Round157 eyes: creator kit panel, pause, bag,
## skills fat bars at phone aspect.
##   xvfb-run godot --resolution 2400x1080 \
##     -s tests/round157_fat_bars_shot.gd
func _init() -> void:
	root.size = Vector2i(2400, 1080)
	var hub: Node = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	for i in 20:
		await process_frame
	hub._open_vessel_creator()
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round157_creator.png")
	print("SHOT round157 creator")
	hub.queue_free()
	for i in 5:
		await process_frame
	var main: Node = load("res://game/main.tscn").instantiate()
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
	for i in 15:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round157_pause.png")
	print("SHOT round157 pause")
	main._toggle_bag_panel()
	for i in 15:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round157_bag.png")
	print("SHOT round157 bag")
	main._toggle_skill_panel()
	for i in 15:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round157_skills.png")
	print("SHOT round157 skills")
	quit(0)

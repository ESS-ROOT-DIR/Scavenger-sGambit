extends SceneTree
## Orbiting Blade Storm shot: three blades, better skin.
## xvfb-run godot --resolution 1280x720 -s tests/orbiting_blades_shot.gd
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
	for r in main._relics:
		if r.id == "orbiting_blades":
			main._grant_relic(r)
	for i in 20:
		main._tick_orbitals(0.016)
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/orbiting_blades.png")
	print("SHOT orbiting_blades count=", main._orbitals.size())
	quit(0)

extends SceneTree
## Round eighteen eyes: orbital blades around the
## player with a rival in contact range and a fire
## zone burning beside them, phone aspect.
## xvfb-run godot --resolution 1280x720 -s tests/round18_gaps_shot.gd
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
	main._player.global_position = Vector3(0, 1.0, 14)
	if not main._rivals.is_empty():
		var foe: Node3D = main._rivals[0]
		foe.global_position = main._player.global_position \
			+ Vector3(3.4, 0.2, 2.6)
		main._class_zones.append({
			"pos": main._player.global_position + Vector3(1.7, 0.2, 1.3), "left": 3.0,
			"radius": 1.6, "kind": "fire"})
	for i in 30:
		main._player.global_position = Vector3(0, 1.0, 14)
		if not main._rivals.is_empty():
			main._rivals[0].global_position = \
				main._player.global_position \
				+ Vector3(3.4, 0.2, 2.6)
			main._rivals[0].velocity = Vector3.ZERO
		main._tick_orbitals(0.016)
		main._tick_new_classes(0.016)
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round18_gaps.png")
	print("SHOT round18 orbitals=", main._orbitals.size())
	quit(0)

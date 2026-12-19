extends SceneTree
## CC visuals eyes-on (Micheal 2026-12-19): stunned rival
## stars, rooted player coils, slowed rival ring.
## xvfb-run godot --resolution 1280x720 -s tests/cc_visuals_shot.gd
func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("archer")
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
	var at: Vector3 = main._player.global_position
	var r0: Node3D = main._rivals[0]
	var r1: Node3D = main._rivals[1]
	r0.global_position = at + Vector3(-2.2, 0.2, -1.0)
	r1.global_position = at + Vector3(2.2, 0.2, -1.0)
	for r in main._rivals:
		if r != r0 and r != r1:
			r.global_position = at + Vector3(40, 0, 40)
	r0.set_meta("stun_left", 30.0)
	main._player.set_meta("slow_left", 30.0)
	main._player.set_meta("slow_amount", 0.9)
	main._player.set_meta("slow_decay", true)
	r1.set_meta("slow_left", 30.0)
	r1.set_meta("slow_amount", 0.5)
	r1.set_meta("slow_decay", false)
	for i in 20:
		# Reveal restore clears player slow; reapply staging.
		main._player.set_meta("slow_left", 30.0)
		main._player.set_meta("slow_amount", 0.9)
		main._player.set_meta("slow_decay", true)
		r0.set_meta("stun_left", 30.0)
		r1.set_meta("slow_left", 30.0)
		r0.global_position = at + Vector3(-2.2, 0.2, -1.0)
		r1.global_position = at + Vector3(2.2, 0.2, -1.0)
		r0.velocity = Vector3.ZERO
		r1.velocity = Vector3.ZERO
		if r0.brain: r0.brain.enabled = false
		if r1.brain: r1.brain.enabled = false
		main._tick_creatures(0.016)
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/cc_visuals.png")
	print("CC SHOT saved ", img.get_size(), " player slow=",
		main._player.get_meta("slow_left", 0.0), " decay=",
		main._player.get_meta("slow_decay", false), " cc=",
		main._player.get_node_or_null("CCVisuals"))
	quit(0)

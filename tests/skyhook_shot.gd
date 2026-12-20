extends SceneTree
## Skyhook eyes-on (Micheal 2026-12-19): Zephyr L7
## mid-pull toward the foe, foe unmoved, ring at foe.
## xvfb-run godot --resolution 1280x720 -s tests/skyhook_shot.gd
func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("climber")
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	main._started = true
	main._revealed = true
	main._transition_stage = -1
	main._level = 7
	main._recompute_stats(false)
	var at: Vector3 = main._player.global_position
	var foe: Node3D = main._rivals[0]
	for r in main._rivals:
		if r != foe:
			r.global_position = at + Vector3(40, 0, 40)
		if r.brain:
			r.brain.enabled = false
	foe.global_position = at + Vector3(0, 0.2, -9.0)
	main._rival_entry(foe.rival_name)["disposition"] = "enemy"
	main._player.facing_yaw = 0.0
	main._player._dash_cooldown = 0.0
	var ok: bool = main._zephyr_skyhook()
	# Freeze mid-pull: halfway to the anchor, grappling.
	main._player.global_position = at + Vector3(0, 0.9, -4.5)
	for i in 10:
		foe.global_position = at + Vector3(0, 0.2, -9.0)
		foe.velocity = Vector3.ZERO
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/skyhook_pull.png")
	print("SKYHOOK SHOT saved ", img.get_size(),
		" ok=", ok, " dash_left=", main._player._dash_left,
		" grappling=", main._player.grappling)
	quit(0)

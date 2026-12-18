extends SceneTree
## Hyperion eyes-on: iron chakram start, dash previous
## medallion, jump spin, attack donut, 3x donut in flight.
## xvfb-run godot --resolution 1280x720 -s tests/hyperion_chakram_shot.gd
func _init() -> void:
	root.size = Vector2i(1280, 720)
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("starfall")
	for i in 600:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	main._started = true
	main._revealed = true
	main._level = 5
	if main._loading_overlay:
		main._loading_overlay.visible = false
	if main._panel:
		main._panel.visible = false
	main._cam_yaw = 0.0
	main._cam_dist = 9.0
	for r in main._rivals:
		r.global_position = main._player.global_position + Vector3(40, 0, 40)
	for c in main._creatures:
		c.global_position = main._player.global_position + Vector3(-40, 0, 40)
	var rival: Node3D = main._rivals[0]
	rival.global_position = main._player.global_position + Vector3(0.8, 0, -11.0)
	for i in 10:
		await process_frame
		main._touch.skill_class = "starfall"
		main._touch.dash_class_unlocked = true
		main._touch.jump_class_unlocked = true
		main._touch.queue_redraw()
	main._attack_cooldown = 0.0
	main._try_attack()
	# Donut downrange for the size read (xvfb frames outrun it).
	var shot: Node3D = load("res://addons/combat/projectile.gd").new()
	shot.setup(main._best_weapon(), Vector3(0, 0, -1), main._player,
		"player", 1.0)
	main.add_child(shot)
	shot.global_position = main._player.global_position + Vector3(-2.6, 1.6, -3.5)
	shot.set_physics_process(false)
	# Let the donut get downrange, still outbound.
	for i in 5:
		await process_frame
		main._touch.skill_class = "starfall"
		main._touch.dash_class_unlocked = true
		main._touch.jump_class_unlocked = true
		main._touch.queue_redraw()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/hyperion_chakram.png")
	print("HYPERION SHOT weapon=", main._best_weapon().title,
		" dash=", main._touch.icon_for("dash").resource_path.get_file(),
		" jump=", main._touch.icon_for("jump").resource_path.get_file(),
		" attack=", main._touch.icon_for("attack").resource_path.get_file())
	quit(0)

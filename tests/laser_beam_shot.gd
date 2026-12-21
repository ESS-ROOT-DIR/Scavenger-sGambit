extends SceneTree
## Merlin laser full length to rival, laser attack icon.
## xvfb-run godot --resolution 1280x720 -s tests/laser_beam_shot.gd
func _init() -> void:
	root.size = Vector2i(1280, 720)
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("mage")
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
	main._started = true
	main._revealed = true
	main._abilities.weapons.append(load("res://data/weapons/wooden_staff.tres"))
	main._sync_equipped_weapon()
	main._cam_yaw = 0.0
	main._cam_dist = 6.0
	for r in main._rivals:
		r.global_position = main._player.global_position + Vector3(40, 0, 40)
	for c in main._creatures:
		c.global_position = main._player.global_position + Vector3(-40, 0, 40)
	var rival: Node3D = main._rivals[0]
	rival.global_position = main._player.global_position + Vector3(1.5, 0, -10.0)
	for i in 10:
		await process_frame
	for i in 6:
		main._attack_cooldown = 0.0
		main._try_attack()
		await process_frame
	main._attack_cooldown = 0.0
	main._try_attack()
	await process_frame
	root.get_texture().get_image().save_png("res://docs/shots/laser_beam.png")
	print("LASER bubble ", main._player.get_node_or_null("ShieldBubble"), " vis ", main._player.get_node("ShieldBubble").bubble_visible(), " alpha ", main._player.get_node("ShieldBubble").bubble_alpha())
	print("LASER held ", main._body_anim(main._player).held_origin(), " player ", main._player.global_position, " shield ", main._player_health.shield, "/", main._player_health.shield_max)
	print("LASER SHOT beam_pool ", main._beam_pool.size(),
		" scale ", main._beam_pool[0]["node"].scale if not main._beam_pool.is_empty() else "none")
	quit(0)

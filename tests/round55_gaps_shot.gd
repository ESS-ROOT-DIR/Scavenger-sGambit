extends SceneTree
## Round fifty-five eyes: Atlas with Armory owned,
## Skills gear rows showing weapon/armor now and
## next tier costs; second shot Armory locked so
## the lock text reads.
func _shot(path: String) -> void:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("SHOT ", path)
func _init() -> void:
	root.size = Vector2i(2400, 1080)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 15:
		await process_frame
	farm.meta.seed_stock = {"herb": 12, "swift_mint": 5,
		"frost_mint": 0, "gold_wheat": 7,
		"ember_pepper": 3, "shadow_cap": 2}
	farm.hand_seed = "gold_wheat"
	farm.player.position = Vector3(12, farm.player.position.y, -8)
	farm._refresh_hud()
	await _shot("res://docs/shots/round55_seed_row.png")
	farm.queue_free()
	for i in 5:
		await process_frame
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	for i in 15:
		await process_frame
	main._reset_run(false)
	main._start_run("shield")
	# Countdown sequence on the real cover, before
	# reveal sync can hide it.
	main.set_process(false)
	for left in [4.6, 2.5, 0.8]:
		main._loading_overlay.visible = true
		main._countdown_shown = ""
		main._update_countdown(left)
		await _shot("res://docs/shots/round55_countdown_%d.png"
			% int(ceil(left)))
	main.set_process(true)
	for i in 600:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
	if "armory" not in main._meta.unlocks:
		main._meta.unlocks.append("armory")
	main.set_meta("armor_id", "iron_armor")
	main.set_meta("armor_step", 1)
	main._armor_affix = load(
		"res://game/gear_affixes.gd").affix_of(
		"purple", "of_ruin")
	main._toggle_skill_panel()
	await _shot("res://docs/shots/round55_gear_rows.png")
	main._meta.unlocks.erase("armory")
	main._toggle_skill_panel()
	main._toggle_skill_panel()
	await _shot("res://docs/shots/round55_gear_locked.png")
	quit()

extends SceneTree
## Mailbox gift panel + Endless lock shots.
## xvfb-run godot --resolution 1280x720 -s tests/endless_gifts_shot.gd
func _init() -> void:
	root.size = Vector2i(1280, 720)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 60:
		await process_frame
	farm.meta.gift_stock = {"heartseed": 3, "moonpetal": 2,
		"eclipse_keepsake": 1}
	farm.meta.ensure_rivals()
	farm._mail_gift_selected = "moonpetal"
	farm._show_mail_panel()
	for i in 15:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/mailbox_gifts.png")
	print("SHOT mailbox_gifts panel=", farm.bag_panel != null)
	farm.queue_free()
	await process_frame
	var matches = load("res://game/matches.tscn").instantiate()
	root.add_child(matches)
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/endless_lock.png")
	print("SHOT endless_lock unlocked=", matches._meta.endless_unlocked())
	matches.queue_free()
	await process_frame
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
	for i in 30:
		main._tick_orbitals(0.016)
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/orbiting_blades.png")
	print("SHOT orbiting_blades count=", main._orbitals.size())
	quit(0)

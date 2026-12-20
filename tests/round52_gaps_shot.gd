extends SceneTree
## Round fifty-two eyes: grey recipe popup over grill,
## hoe cycle elbows back, arms released after walk away.
## xvfb-run godot --resolution 2400x1080 -s tests/round52_gaps_shot.gd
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
	farm.phase = "day"
	farm.weather = "clear"
	for i in 15:
		await process_frame
	farm.meta.crop_stock = {}
	farm.meta.farm_herbs = 0
	farm.meta.embers = 0
	farm.meta.fish_stock = {}
	farm._show_bag("grill", true)
	for i in 4:
		await process_frame
	var grey: Button = farm.find_child(
		"RecipeCraftButton_fishing_meal", true, false)
	grey.pressed.emit()
	await _shot("res://docs/shots/round52_recipe_popup.png")
	var overlay: Control = farm.find_child(
		"RecipePopupOverlay", true, false)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(10, 10)
	overlay.gui_input.emit(click)
	farm.bag_panel.visible = false
	# Hoe sequence, profile camera like hoe_shot.
	while farm.meta.farm_plots.size() < 1:
		farm.meta.farm_plots.append({"state": "empty"})
	farm.meta.farm_plots[0] = {"state": "watered",
		"watered": true, "seed_kind": "herb"}
	farm._refresh_crops()
	farm.player.position = farm.plot_pos[0] \
		+ Vector3(0, 0.15, 1.75)
	farm.player.velocity = Vector3.ZERO
	farm._start_tend(0)
	farm.set_process(false)
	farm.player.set_process(false)
	var limb = farm.player.get_node_or_null("LimbAnim")
	if limb: limb.set_process(false)
	for entry in [[0.30, "lift"], [0.46, "bite"],
			[0.68, "drag"]]:
		var t: float = 1.6 * float(entry[0])
		for i in 5:
			farm.tend_start_unix = \
				Time.get_unix_time_from_system() - t
			farm.tend_t = t
			farm.player.position = farm.plot_pos[0] \
				+ Vector3(0, 0.15, 1.75)
			farm.player.velocity = Vector3.ZERO
			farm._update_tend(0.016)
			farm.cam.position = farm.player.position \
				+ Vector3(-4.6, 2.1, 0.6)
			farm.cam.look_at(farm.player.position
				+ Vector3(0, 0.9, -0.5))
			await process_frame
		await _shot("res://docs/shots/round52_hoe_%s.png"
			% str(entry[1]))
	# Walk away: arms release to locomotion rest.
	farm.set_process(true)
	farm.player.position += Vector3(0, 0, 3.0)
	farm._update_tend(0.016)
	for i in 5:
		farm.cam.position = farm.player.position \
			+ Vector3(-4.6, 2.1, 0.6)
		farm.cam.look_at(farm.player.position
			+ Vector3(0, 0.9, -0.5))
		await process_frame
	await _shot("res://docs/shots/round52_walkaway.png")
	farm.queue_free()
	await process_frame
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	for i in 15:
		await process_frame
	await _shot("res://docs/shots/round52_hub.png")
	quit()

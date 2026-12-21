extends SceneTree
## Round sixty-three eyes: recipe chain menus, grey
## popup, farm HUD element, pour down at feet.
## xvfb-run godot --resolution 2400x1080 -s tests/round63_gaps_shot.gd
func _shot(path: String) -> void:
	await process_frame
	root.get_texture().get_image().save_png(path)
	print("SHOT ", path)

func _init() -> void:
	root.size = Vector2i(1600, 900)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 4:
		await process_frame
	farm.meta.fish_stock = {"perch": 6, "carp": 3,
		"catfish": 2}
	farm.meta.crop_stock = {"grilled_fish_grey": 4,
		"gold_wheat": 3, "swift_mint": 3,
		"shadow_cap": 3, "frost_mint": 3,
		"ember_pepper": 3, "berry": 3}
	farm.meta.farm_herbs = 20
	farm.meta.water_can = 2
	farm._show_bag("grill", true)
	for i in 4:
		await process_frame
	await _shot("res://docs/shots/round63_grill.png")
	farm._show_bag("oven", true)
	for i in 4:
		await process_frame
	await _shot("res://docs/shots/round63_oven.png")
	var rare: Button = farm.find_child(
		"MealCraftButton_rare", true, false)
	if rare:
		rare.pressed.emit()
	for i in 4:
		await process_frame
	await _shot("res://docs/shots/round63_popup.png")
	farm.bag_panel.visible = false
	var overlay = farm.find_child(
		"RecipePopupOverlay", true, false)
	if overlay:
		overlay.queue_free()
	# Farm element + pour sequence at a plot.
	var pp: Vector3 = farm.plot_pos[0]
	farm.player.position = farm.terrain.ground_position(
		pp.x, pp.z + 2.2, 0.1)
	farm.player.velocity = Vector3.ZERO
	farm.player.facing_yaw = 0.0
	farm.cam_yaw = 1.25
	farm.cam_dist = 6.0
	while farm.meta.farm_plots.size() < 2:
		farm.meta.farm_plots.append({"state": "empty"})
	farm.meta.farm_plots[1] = {"state": "half",
		"seed_kind": "herb",
		"half_at": int(Time.get_unix_time_from_system()) - 3600}
	farm._refresh_crops()
	farm._refresh_hud()
	farm.hud_farm_element.visible = true
	for i in 25:
		await process_frame
	await _shot("res://docs/shots/round63_farm_element.png")
	farm._start_water(0)
	for step in 3:
		farm.water_t = farm.meta.water_seconds() \
			* (0.3 + 0.2 * step)
		farm.tool_t = 999.0
		farm._update_water(0.0)
		farm._update_tool(0.0)
		await _shot(
			"res://docs/shots/round63_pour_%d.png" % step)
	# Filling: can in hand, no stream.
	farm.water_plot = -1
	farm._set_action_bar(false)
	farm._show_tool("watering_can", 999.0)
	farm._update_tool(0.0)
	await _shot("res://docs/shots/round63_fill.png")
	# Vesta ascension: princess float at roost height.
	farm.player.set_class("healer")
	farm.player.pose_flag = "princess_float"
	farm.player.position = farm.terrain.ground_position(
		pp.x, pp.z + 2.2, 5.0)
	farm.cam_dist = 9.0
	for i in 25:
		await process_frame
	await _shot("res://docs/shots/round63_vesta_ascent.png")
	quit()

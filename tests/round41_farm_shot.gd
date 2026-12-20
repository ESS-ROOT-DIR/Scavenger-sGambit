extends SceneTree
## Round forty-one farm eyes: watering pour, HUD pier
## bait, fence seed/water, bag bait, no crafting btn.
func _shot(path: String) -> void:
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("SHOT ", path)

func _init() -> void:
	root.size = Vector2i(1600, 720)
	print("STEP load farm")
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 15:
		await process_frame
	print("STEP farm ready plots=", farm.plot_pos.size())
	if farm.plot_pos.size() > 0:
		var pp: Vector3 = farm.plot_pos[0]
		farm.player.position = pp + Vector3(0, 0, 1.7)
		farm.player.facing_yaw = 0.0
		farm.cam_yaw = 1.57
		farm.cam_dist = 3.6
		farm._start_water(0)
		farm.water_t = farm.meta.water_seconds() * 0.5
		for i in 6:
			farm.water_t = farm.meta.water_seconds() * 0.5
			farm.tool_t = 99.0
			farm.water_start_unix = Time.get_unix_time_from_system() - farm.meta.water_seconds() * 0.5
			await process_frame
		farm.set_process(false)
		farm._update_tool(0.016)
		await _shot("res://docs/shots/round41_watering.png")
		farm.set_process(true)
		print("SHOT tool visible=", farm.tool.visible,
			" pos=", farm.tool.global_position,
			" player=", farm.player.global_position,
			" water_plot=", farm.water_plot,
			" tool_t=", farm.tool_t)
		print("SHOT watering stream=",
			farm.tool.find_child("WaterStream", true, false) != null
			if farm.tool else false,
			" tool=", farm.tool_name)
		farm.water_plot = -1
		if farm.tool:
			farm.tool.visible = false
	print("STEP pier")
	var pier: Dictionary = farm.layout.get("pier", {})
	var landing: Vector2 = pier.get("landing", Vector2.ZERO)
	var dir: Vector2 = pier.get("dir", Vector2(-1, 0))
	var mid: Vector2 = landing + dir * 2.0
	farm.player.position = Vector3(mid.x, farm.player.position.y, mid.y)
	for i in 8:
		await process_frame
	await _shot("res://docs/shots/round41_hud_pier.png")
	print("SHOT pier bait_visible=", farm.bait_button.visible,
		" seed_visible=", farm.hud_seed.visible,
		" buttons=", farm.touch.buttons().keys())
	print("STEP fence")
	farm.player.position = Vector3(21 - 2.5,
		farm.player.position.y, -8 - 2.5)
	for i in 8:
		await process_frame
	await _shot("res://docs/shots/round41_hud_fence.png")
	print("SHOT fence seed_visible=", farm.hud_seed.visible,
		" water_visible=", farm.hud_water.visible,
		" bait_visible=", farm.bait_button.visible)
	print("STEP bag")
	farm.meta.bait_stock = {"worm": 5, "bread": 2, "glow_grub": 1}
	farm.pond.bait_stock.add("worm", 5)
	farm.pond.bait_stock.add("bread", 2)
	farm.pond.bait_stock.add("glow_grub", 1)
	farm._show_bag("bag", true)
	await _shot("res://docs/shots/round41_bag_bait.png")
	print("SHOT bag bait grid=",
		farm.find_child("BagBaitGrid", true, false) != null)
	farm.meta.meals = 2
	farm._show_bag("bag", true)
	await _shot("res://docs/shots/round41_bag_meal.png")
	print("SHOT bring button=",
		farm.find_child("BringFishDinnerButton", true, false) != null)
	farm.bag_panel.visible = false
	farm._caught_banner("perch")
	await _shot("res://docs/shots/round41_caught.png")
	print("SHOT caught name=", farm.caught_name.text,
		" name=", farm.caught_name.text,
		" visible=", farm.caught_name.visible,
		" sound=", farm.last_caught_sound)
	quit(0)

extends SceneTree
## Round forty-five eyes: bag ember tally, plot row.
func _shot(path: String) -> void:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("SHOT ", path)
func _init() -> void:
	root.size = Vector2i(1600, 720)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 15:
		await process_frame
	farm.meta.embers = 7
	farm.meta.gold = 5000
	farm._show_bag("bag")
	await _shot("res://docs/shots/round45_bag_embers.png")
	farm._show_bag("shop")
	await _shot("res://docs/shots/round45_plot_row.png")
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	for i in 15:
		await process_frame
	main._reset_run(false)
	main._start_run("shield")
	for i in 600:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
	main._meta.brought_meals = [{"kind": "food", "tier": "basic"}]
	main._meta.active_food = "basic"
	main._meta.active_food_until = int(Time.get_unix_time_from_system()) + 900
	main._meta.start_battle_elixir()
	main._refresh_hotbar()
	await _shot("res://docs/shots/round45_meal_hud.png")
	main._toggle_skill_panel()
	await _shot("res://docs/shots/round45_skills_buffs.png")
	quit()

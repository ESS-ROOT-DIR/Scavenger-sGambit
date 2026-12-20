extends SceneTree
## Round forty eyes: brick oven fishing meal row lit,
## buff chip named. xvfb-run godot --resolution
## 2400x1080 -s tests/round40_gaps_shot.gd
func _init() -> void:
	root.size = Vector2i(2400, 1080)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 15:
		await process_frame
	farm.meta.fish_stock = {"minnow": 2}
	farm.meta.crop_stock["berry"] = 2
	farm.meta.crop_stock["swift_mint"] = 2
	farm.meta.embers = 5
	farm.meta.active_recipe = "fishing_meal"
	farm.meta.active_recipe_until = int(
		Time.get_unix_time_from_system()) + 1200
	farm._refresh_hud()
	farm._show_bag("oven", true)
	for i in 10:
		await process_frame
	var row: Button = farm.find_child(
		"RecipeCraftButton_fishing_meal", true, false)
	if row:
		row.grab_focus()
		var anc: Node = row.get_parent()
		while anc and not anc is ScrollContainer:
			anc = anc.get_parent()
		if anc:
			anc.ensure_control_visible(row)
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round40_fishing_meal.png")
	print("SHOT round40 row=", row.text if row else "missing",
		" modulate=", row.modulate if row else "")
	# Cast bar pong eyes: green center, yellow sides.
	farm.bag_panel.visible = false
	farm.pond.session.start_cast("day", 5)
	farm.pond.session.tick(700.0)
	farm._animate_bobber()
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round40_castbar.png")
	print("SHOT round40 castbar frac=",
		farm.pond.session.sweep_fraction())
	# Bubble letters + bait HUD + koi banner eyes.
	farm.meta.selected_bait = "glow_grub"
	farm.meta.bait_stock["glow_grub"] = 4
	farm.pond.bait_stock.add("glow_grub", 4)
	farm._refresh_hud()
	farm.cast_word.text = "PERFECT!!"
	farm.cast_word.modulate = Color(1.0, 0.75, 0.15)
	farm._koi_cash_in({"koi_tier": "blaze",
		"embers_gained": 80})
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round40_koi_bubble.png")
	print("SHOT round40 bait=", farm.bait_button.text,
		" visible=", farm.bait_button.visible,
		" seed_visible=", farm.hud_seed.visible,
		" water_visible=", farm.hud_water.visible)
	quit(0)

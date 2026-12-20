extends SceneTree
## Round twenty-one eyes: farm bag legendary meal row,
## name side readable, affix side ellipsizes instead
## of clipping the name, phone aspect.
## xvfb-run godot --resolution 1280x720 -s tests/round21_gaps_shot.gd
func _init() -> void:
	root.size = Vector2i(1280, 720)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	farm.meta.food_stock = {"legendary": 2, "basic": 1}
	farm.meta.food_items = [
		{"tier": "legendary", "rarity": "legendary",
			"affixes": [
				{"title": "of Ruin", "damage": 0.12},
				{"title": "of the Bear", "heal": 0.10},
				{"title": "of Swiftness", "haste": 0.08}]},
		{"tier": "legendary", "rarity": "grey",
			"affixes": []},
		{"tier": "basic", "rarity": "grey", "affixes": []}]
	farm.meta.meal_double_ready = true
	farm._show_bag("bag")
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round21_gaps.png")
	var eat: Button = farm.bag_panel.find_child(
		"EatFoodButton_legendary", true, false)
	print("SHOT round21 eat visible=", eat != null,
		" text=", eat.text if eat else "")
	quit(0)

extends SceneTree
## Round 104 eyes: grill and oven recipe cards.
## xvfb-run godot --resolution 2400x1080 -s tests/round104_recipe_cards_shot.gd
func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 30:
		await process_frame
	farm.meta.crop_stock = {"gold_wheat": 9, "herb": 9,
		"berry": 9, "swift_mint": 9, "shadow_cap": 9,
		"ember_pepper": 9, "frost_mint": 9,
		"grilled_fish_grey": 9, "grilled_fish_green": 9,
		"grilled_fish_blue": 9}
	farm.meta.farm_herbs = 99
	farm.meta.fish_stock = {"chub": 9, "carp": 9,
		"catfish": 9}
	for mode in ["grill", "oven"]:
		farm._show_bag(mode, true)
		for i in 20:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png(
			"res://docs/shots/round104_%s_cards.png" % mode)
		print("ROUND104 SHOT ", mode, " ", img.get_size())
	quit(0)

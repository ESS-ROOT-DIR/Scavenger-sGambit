extends SceneTree
## Round 103 eyes: cauldron recipe cards.
## xvfb-run godot --resolution 2400x1080 -s tests/round103_cauldron_cards_shot.gd
func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 30:
		await process_frame
	farm.meta.crop_stock = {"berry": 9, "spice": 9,
		"swift_mint": 9, "mushroom": 9, "shadow_cap": 9,
		"ember_pepper": 9, "frost_mint": 9}
	farm.meta.embers = 99
	farm._show_bag("cauldron", true)
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/round103_cauldron_cards.png")
	print("ROUND103 SHOT saved ", img.get_size())
	quit(0)

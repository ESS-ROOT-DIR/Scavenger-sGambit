extends SceneTree
## Round sixty-five eyes: cauldron elixirs only,
## tier and ember scale on rows, no glow grub.
## xvfb-run godot --resolution 1600x720 -s tests/round65_gaps_shot.gd
func _init() -> void:
	root.size = Vector2i(1600, 720)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 15:
		await process_frame
	farm.meta.crop_stock = {"berry": 9, "spice": 9,
		"swift_mint": 9, "mushroom": 9,
		"shadow_cap": 9, "ember_pepper": 9,
		"frost_mint": 0}
	farm.meta.farm_herbs = 9
	farm.meta.embers = 9
	farm._show_bag("cauldron", true)
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round65_cauldron.png")
	print("SHOT round65_cauldron")
	quit()

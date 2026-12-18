extends SceneTree
## Farm shop/rewards screenshot, phone aspect:
## xvfb-run godot --resolution 1280x720 -s tests/farm_ad_shot.gd
## Collapsed default, then dropdown open.
func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 15:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/farm_ad_panel.png")
	print("FARM REWARDS COLLAPSED saved ", img.get_size())
	farm.rewards_b.pressed.emit()
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	img = root.get_texture().get_image()
	img.save_png("res://docs/shots/farm_rewards_open.png")
	print("FARM REWARDS OPEN saved ", img.get_size())
	farm.rewards_b.pressed.emit()
	farm._show_bag("shop")
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	img = root.get_texture().get_image()
	img.save_png("res://docs/shots/farm_shop_offers.png")
	print("FARM SHOP OFFERS saved ", img.get_size())
	quit(0)

extends SceneTree
## Round sixty-eight eyes: farm shop premium rows.
## xvfb-run godot --resolution 1600x720 -s tests/round68_gaps_shot.gd
func _init() -> void:
	root.size = Vector2i(1600, 720)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 15: await process_frame
	farm.meta.gold = 5000
	farm.meta.gems = 500
	farm.meta.embers = 0
	farm.meta.victories = 1
	farm._show_bag("shop", true)
	for i in 8: await process_frame
	var scroll: ScrollContainer = farm.bag_panel.find_child("PanelScroll", true, false)
	if scroll: scroll.scroll_vertical = 1400
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://docs/shots/round68_shop_premium.png")
	print("SHOT round68 shop premium")
	quit(0)

extends SceneTree
## Round one hundred forty-one eyes: farm
## with shop toggle confirmed on, Shop
## button visible, building and path live.
## xvfb-run godot --resolution 2400x1080 -s
## tests/round141_shop_shot.gd
func _init() -> void:
	root.size = Vector2i(2400, 1080)
	var farm: Node = load(
		"res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 12:
		await process_frame
	farm._refresh_hud()
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round141_farm_shop.png")
	print("SHOT round141_farm_shop")
	quit(0)

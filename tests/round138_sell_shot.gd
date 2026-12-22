extends SceneTree
## Round one hundred thirty-eight eyes: farm
## shop Sell materials button (same cart icon)
## and the vendored shop_assist manual sell
## interface over a banked haul.
## xvfb-run godot --resolution 2400x1080 -s
## tests/round138_sell_shot.gd
func _init() -> void:
	root.size = Vector2i(2400, 1080)
	var farm: Node = load(
		"res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	farm.meta.shop_unlocked = true
	farm.meta.gold = 321
	farm.meta.material_bank = {"wood": 42,
		"stone": 18, "herb": 25, "iron_ore": 9,
		"ironwood": 6, "hide": 11, "mithril": 3,
		"heartwood": 2}
	farm._refresh_hud()
	farm._show_bag("shop", true)
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round138_shop_sell_button.png")
	print("SHOT round138_shop_sell_button")
	farm._open_sell_materials()
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round138_sell_interface.png")
	print("SHOT round138_sell_interface")
	quit(0)

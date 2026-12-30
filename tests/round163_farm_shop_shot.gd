extends SceneTree
## Round one hundred sixty-three eyes: farm Shop
## panel (Sell materials, Relic Mastery workstation)
## and the shop_assist sell interface, before and
## after the catalog sync. Zero drift is the pass.
## xvfb-run godot --resolution 2400x1080 -s
## tests/round163_farm_shop_shot.gd
func _init() -> void:
	root.size = Vector2i(2400, 1080)
	var farm: Node = load(
		"res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 12:
		await process_frame
	farm.meta.shop_unlocked = true
	farm.meta.gold = 321
	farm.meta.gems = 500
	farm.meta.material_bank = {"wood": 42,
		"stone": 18, "herb": 25, "iron_ore": 9,
		"ironwood": 6, "hide": 11, "mithril": 3,
		"heartwood": 2}
	farm.meta.class_relics = {"shield": ["static_core"]}
	farm.meta.relic_mastery = {"shield": {
		"static_core": {"level": 5, "xp": 0,
			"affixes": []}}}
	farm.meta.mastery_seal_ready = true
	farm._refresh_hud()
	farm._show_bag("shop", true)
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round163_farm_shop.png")
	print("SHOT round163_farm_shop")
	farm._open_sell_materials()
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round163_sell_interface.png")
	print("SHOT round163_sell_interface")
	quit(0)

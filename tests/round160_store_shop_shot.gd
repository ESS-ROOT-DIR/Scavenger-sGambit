extends SceneTree
## Round one hundred sixty eyes: Gem Store clean,
## farm Shop owns Relic Mastery workstation.
## xvfb-run godot --resolution 2400x1080 -s
## tests/round160_store_shop_shot.gd
func _init() -> void:
	root.size = Vector2i(2400, 1080)
	var hub: Node = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	for i in 12:
		await process_frame
	hub._meta.class_relics = {"shield": ["static_core"]}
	hub._meta.relic_mastery = {"shield": {
		"static_core": {"level": 5, "xp": 0,
			"affixes": []}}}
	hub._toggle_gem_store()
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round160_gem_store.png")
	hub.queue_free()
	await process_frame
	var farm: Node = load(
		"res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 12:
		await process_frame
	farm.meta.shop_unlocked = true
	farm.meta.class_relics = {"shield": ["static_core"]}
	farm.meta.relic_mastery = {"shield": {
		"static_core": {"level": 5, "xp": 0,
			"affixes": []}}}
	farm.meta.mastery_seal_ready = true
	farm.meta.gems = 500
	farm._show_bag("shop", true)
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round160_farm_shop.png")
	print("SHOT round160_store_shop")
	quit(0)

extends SceneTree
## Round thirty-six eyes: farm shop rod rows gold,
## sweeping cast bar mid-sweep perfect zone marked.
func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(path)
	print("SHOT ", path, " ", img.get_size())

func _init() -> void:
	root.size = Vector2i(1280, 720)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 30:
		await process_frame
	farm.meta.gold = 5000
	farm.meta.embers = 100
	farm._show_bag("shop", true)
	for i in 10:
		await process_frame
	var scroll = farm.find_child("PanelScroll", true, false)
	if scroll:
		scroll.scroll_vertical = 900
	for i in 10:
		await process_frame
	await _shot("res://docs/shots/round36_shop.png")
	farm.bag_panel.visible = false
	# Cast bar mid-sweep: start session sweep, tick to
	# near center, force bar visible through animate.
	farm.pond.session.start_cast("day", 5, "twig", "worm")
	farm.pond.session.tick(520.0)
	farm._animate_bobber()
	for i in 5:
		await process_frame
	farm._animate_bobber()
	await _shot("res://docs/shots/round36_castbar.png")
	quit(0)

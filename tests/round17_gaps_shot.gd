extends SceneTree
## Round seventeen eyes-on: farm shop ready-light.
## Sixty gold, seven plots owned, no embers: herb seed
## row lit green, plot and fertilizer rows plain.
## Lit exactly when buyable, every row. Phone aspect.
## xvfb-run godot --resolution 1280x720 -s tests/round17_gaps_shot.gd

func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 8:
		await process_frame
	farm.meta.gold = 60
	farm.meta.plot_count = 7
	farm.meta.embers = 0
	farm.meta.best_act = 4
	farm._show_bag("shop", true)
	for i in 6:
		await process_frame
	var seed_b: Button = farm.find_child(
		"SeedBuyButton_herb", true, false)
	var plot_b: Button = farm.find_child(
		"PlotBuyButton", true, false)
	print("ROUND17 SHOT seed_modulate=", seed_b.modulate,
		" plot_modulate=", plot_b.modulate)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round17_gaps.png")
	quit(0)

extends SceneTree
## Round forty-eight eyes: cooking menus succinct
## descriptions no owned counts (grill/cauldron/oven),
## shard shop locks only on unmet difficulty gates,
## green highlight purchasable.
## xvfb-run godot --resolution 1600x720 -s tests/round48_gaps_shot.gd
func _shot(path: String) -> void:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("SHOT ", path)

func _init() -> void:
	root.size = Vector2i(1600, 720)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 15:
		await process_frame
	# Mixed stock: some rows lit, some grey, coloring
	# speaks. No owned counts anywhere in the menus.
	farm.meta.crop_stock = {"gold_wheat": 9, "berry": 9,
		"swift_mint": 9, "ember_pepper": 0,
		"shadow_cap": 9, "frost_mint": 9}
	farm.meta.farm_herbs = 9
	farm.meta.embers = 9
	farm.meta.fish_stock = {"chub": 9, "eel": 0}
	for mode in ["grill", "cauldron", "oven"]:
		farm._show_bag(mode, true)
		await _shot("res://docs/shots/round48_%s.png" % mode)
	farm.queue_free()
	await process_frame
	var matches = load("res://game/matches.tscn").instantiate()
	root.add_child(matches)
	for i in 10:
		await process_frame
	# Beat Normal, shards for Vulcan only: Vulcan green
	# no lock, Merlin gate beaten shards short no lock,
	# Vesta/Lilith/Wukong/Hyperion gates unmet locked.
	matches._meta.victories_by_difficulty = {0: 1}
	matches._meta.unlocks = []
	matches._meta.shards = 600
	matches._meta.season_week = matches._meta.week_key_now()
	matches._show_shard_shop()
	await _shot("res://docs/shots/round48_shard_shop.png")
	quit()

extends SceneTree
## Round178 cooking stations eyes before/after
## sync: tiki yard (grill/cauldron/oven under
## grass roof) plus each station recipe card
## panel, phone aspect, fixed stock.
## xvfb-run godot --resolution 2400x1080 -s \
##   tests/round178_cooking_shot.gd -- before

func _shot(path: String) -> void:
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("SHOT ", path)

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var suffix := str(args[0]) if args.size() > 0 \
		else "after"
	var only := str(args[1]) if args.size() > 1 else ""
	root.size = Vector2i(2400, 1080)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	farm.phase = "day"
	farm.weather = "clear"
	for i in 40:
		await process_frame
	var center: Vector2 = farm.cooking_spots["cauldron"]
	var stand := center + Vector2(0, 2.0)
	farm.player.position = Vector3(stand.x, 0.2, stand.y)
	farm.player.velocity = Vector3.ZERO
	farm.cam_yaw = 0.0
	farm.cam_dist = 9.0
	print("ROUND178 spots ", farm.cooking_spots,
		" refs flames ", farm.cooking_refs["flames"].size(),
		" bubbles ", farm.cooking_refs["bubbles"].size(),
		" lights ", farm.cooking_refs["lights"].size())
	if only == "" or only == "yard":
		await _shot(
			"res://docs/shots/round178_cooking_yard_%s.png"
			% suffix)
	farm.meta.crop_stock = {"gold_wheat": 9, "berry": 9,
		"swift_mint": 9, "ember_pepper": 9,
		"shadow_cap": 9, "frost_mint": 9, "mushroom": 9,
		"spice": 9, "grilled_fish_grey": 9}
	farm.meta.farm_herbs = 9
	farm.meta.embers = 9
	farm.meta.fish_stock = {"chub": 9, "eel": 9}
	for mode in ["grill", "cauldron", "oven"]:
		if only != "" and only != mode:
			continue
		farm._show_bag(mode, true)
		await _shot(
			"res://docs/shots/round178_cooking_%s_%s.png"
			% [mode, suffix])
	quit(0)

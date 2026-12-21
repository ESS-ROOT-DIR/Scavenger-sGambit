extends SceneTree
## Round sixty-six eyes: plot timer yellow black
## border same size over a half-grown crop, spice
## shop row expensive.
## xvfb-run godot --resolution 1600x720 -s tests/round66_gaps_shot.gd
func _init() -> void:
	root.size = Vector2i(1600, 720)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 15:
		await process_frame
	var now := int(Time.get_unix_time_from_system())
	for i in mini(3, farm.meta.farm_plots.size()):
		var plot: Dictionary = farm.meta.farm_plots[i]
		plot["state"] = "half"
		plot["seed_kind"] = "herb"
		plot["half_at"] = now - 43200
		plot["grow_span"] = 86400
		farm.meta.farm_plots[i] = plot
	farm._refresh_crops()
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round66_plot_timers.png")
	farm.meta.gold = 900
	farm._show_bag("shop", true)
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round66_spice_shop.png")
	for station in ["grill", "oven", "cauldron"]:
		farm._show_bag(station, true)
		for i in 8:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(
			"res://docs/shots/round66_" + station + ".png")
	farm.queue_free()
	for i in 5:
		await process_frame
	var matches = load(
		"res://game/matches.tscn").instantiate()
	root.add_child(matches)
	for i in 10:
		await process_frame
	matches._meta.unlocks.append("companion")
	matches._show_companions(false)
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round66_companions.png")
	matches.queue_free()
	for i in 5:
		await process_frame
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.16, 0.14, 0.22)
	environment.ambient_light_source = \
		Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.8, 0.78, 0.85)
	environment.ambient_light_energy = 0.8
	env.environment = environment
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	world.add_child(sun)
	var ActorSkin = load("res://game/actor_skin.gd")
	var visual := Node3D.new()
	visual.position = Vector3(0, 0.85, 0)
	visual.rotation.y = PI
	world.add_child(visual)
	ActorSkin.apply(visual, "phantom", "medium")
	var cam := Camera3D.new()
	cam.position = Vector3(0.6, 1.3, 3.2)
	cam.look_at(Vector3(0, 0.9, 0))
	world.add_child(cam)
	cam.current = true
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round66_lilith.png")
	print("SHOT round66")
	quit()

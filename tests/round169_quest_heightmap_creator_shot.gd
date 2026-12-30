extends SceneTree
## Round169 eyes: same-seed terrain and creator panel
## both orientations before/after the quest,
## heightmap, character_creator alignment slice.
##   xvfb-run godot --resolution 2400x1080 \
##     -s tests/round169_quest_heightmap_creator_shot.gd \
##     -- before
func _snap(suffix: String, what: String) -> void:
	for i in 15:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round169_%s_%s.png"
		% [what, suffix])
	print("SHOT round169 ", what, " ", suffix)

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var suffix := str(args[0]) if args.size() > 0 \
		else "after"
	# Terrain: fixed seed, pads and a path, match size.
	root.size = Vector2i(2400, 1080)
	var world := Node3D.new()
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	world.add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.7, 0.85)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.75, 0.8)
	e.ambient_light_energy = 0.7
	env.environment = e
	world.add_child(env)
	var Heightmap = load(
		"res://addons/heightmap/heightmap.gd")
	var t = Heightmap.new(169, 120.0, "forest")
	t.add_pad(Vector2.ZERO, 6.0, 4.0, 0.0)
	t.add_pad(Vector2(30, -20), 5.0, 3.0, 1.5)
	t.add_path(Vector2(-40, 30), Vector2(40, -30), 1.9,
		Color(0.45, 0.36, 0.24))
	t.build(world)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.look_at_from_position(Vector3(0, 55, 70),
		Vector3.ZERO)
	cam.current = true
	var acc := 0.0
	for iz in 25:
		for ix in 25:
			acc += t.height_at(-60.0 + ix * 5.0,
				-60.0 + iz * 5.0)
	print("ROUND169 terrain height_sum=", acc,
		" walkable=", t.has_walkable_path())
	await _snap(suffix, "terrain")
	world.queue_free()
	for i in 5:
		await process_frame
	# Creator landscape via hub, pinned panel.
	var hub: Node = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	for i in 20:
		await process_frame
	hub._open_vessel_creator()
	for i in 20:
		await process_frame
	var ui: Node = hub._vessel_creator.get_node_or_null(
		"CreatorUI")
	if ui and ui.get_child_count() > 0:
		print("ROUND169 creator landscape panel=",
			(ui.get_child(0) as Control).get_global_rect())
	await _snap(suffix, "creator_land")
	# Creator portrait: resize, reopen fresh.
	hub.queue_free()
	for i in 5:
		await process_frame
	root.size = Vector2i(1080, 2400)
	var hub2: Node = load("res://game/hub.tscn").instantiate()
	root.add_child(hub2)
	for i in 20:
		await process_frame
	hub2._open_vessel_creator()
	for i in 20:
		await process_frame
	var ui2: Node = hub2._vessel_creator.get_node_or_null(
		"CreatorUI")
	if ui2 and ui2.get_child_count() > 0:
		print("ROUND169 creator portrait panel=",
			(ui2.get_child(0) as Control).get_global_rect())
	await _snap(suffix, "creator_port")
	quit(0)

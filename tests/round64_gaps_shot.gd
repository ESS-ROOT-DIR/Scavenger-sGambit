extends SceneTree
## Round sixty-four eyes: Act 3 walk sequence after
## smooth ridge, fill can close-up orientation.
## xvfb-run godot --resolution 2400x1080 -s tests/round64_gaps_shot.gd
const Heightmap := preload("res://addons/heightmap/heightmap.gd")
const NemesisToolkit := preload(
	"res://addons/nemesis_toolkit/nemesis_toolkit.gd")
const Player := preload("res://game/player.gd")
const Rival := preload("res://game/rival.gd")
func _shot(path: String) -> void:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("SHOT ", path)
func _init() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(1600, 900)
	# Fill can close-up first, farm scene.
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 6:
		await process_frame
	var pp: Vector3 = farm.plot_pos[0]
	farm.player.position = farm.terrain.ground_position(
		pp.x - 8.0, pp.z + 4.0, 0.1)
	farm.player.velocity = Vector3.ZERO
	farm.player.facing_yaw = 0.0
	farm.cam_yaw = 1.57
	farm.cam_dist = 6.0
	farm.water_plot = -1
	farm._show_tool("watering_can", 999.0)
	for i in 10:
		farm._update_tool(0.0)
		await process_frame
	await _shot("res://docs/shots/round64_fill_can.png")
	# Pour close-up at the plot, side camera.
	farm.player.position = farm.terrain.ground_position(
		pp.x - 2.2, pp.z, 0.1)
	farm.player.velocity = Vector3.ZERO
	farm.player.facing_yaw = -PI / 2.0
	farm.cam_yaw = 0.0
	farm._start_water(0)
	farm.water_t = farm.meta.water_seconds() * 0.5
	farm.tool_t = 999.0
	for i in 10:
		await process_frame
	farm.set_process(false)
	farm.water_t = farm.meta.water_seconds() * 0.5
	farm.tool.visible = true
	farm.tool_t = 999.0
	farm._update_tool(0.0)
	await _shot("res://docs/shots/round64_pour_can.png")
	farm.queue_free()
	await process_frame
	await process_frame
	# Act 3 steep walk sequence.
	var profile: Array = NemesisToolkit.terrain_profile(2)
	var t = Heightmap.new(99991, 120.0, "forest")
	t.set_shaping(profile[0], profile[1], 4)
	t.set_features(profile[2], profile[3], profile[4],
		profile[5])
	var ground: StaticBody3D = t.build(root)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	root.add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.7, 0.85)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.75, 0.8)
	e.ambient_light_energy = 0.7
	env.environment = e
	root.add_child(env)
	var best := Vector2(-12, -24)
	var grad: Vector2 = t.gradient_at(best.x, best.y)
	var up := grad.normalized()
	var cross := Vector2(-up.y, up.x)
	var player: CharacterBody3D = Player.new()
	player.floor_max_angle = deg_to_rad(75.0)
	root.add_child(player)
	player.set_class("climber")
	var rival: CharacterBody3D = Rival.new()
	rival.setup("Vex", Color(0.5, 0.3, 0.7), "climber")
	root.add_child(rival)
	if rival.brain:
		rival.brain.enabled = false
	var start := best - cross * 3.0
	player.global_position = Vector3(start.x,
		t.height_at(start.x, start.y) + 0.4, start.y)
	var rstart := best + cross * 1.5 + up * 1.0
	rival.global_position = Vector3(rstart.x,
		t.height_at(rstart.x, rstart.y) + 0.4, rstart.y)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	for frame in 3:
		for i in 45:
			player.move_yaw = atan2(-cross.x, -cross.y)
			player.move_input = Vector2(0, 1)
			rival.move_input = Vector2(cross.x, cross.y)
			await physics_frame
		var focus := player.global_position
		var side := Vector3(up.x, 0, up.y)
		cam.global_position = focus - side * 8.0 \
			+ Vector3(0, 3.5, 0)
		cam.look_at(focus + Vector3(0, 0.8, 0), Vector3.UP)
		await _shot(
			"res://docs/shots/round64_slope_%d.png" % frame)
	quit()

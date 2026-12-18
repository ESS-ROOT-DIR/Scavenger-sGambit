extends SceneTree
## Rival HP bar with gold-circle purple-level badge at its
## left, level 7 at 65% HP.
## xvfb-run godot --resolution 1280x720 \
##   -s tests/rival_level_badge_shot.gd

func _init() -> void:
	root.size = Vector2i(1280, 720)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.10, 0.08, 0.16)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.75, 0.72, 0.85)
	environment.ambient_light_energy = 0.7
	env.environment = environment
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.1
	world.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30, 12)
	ground.mesh = plane
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.22, 0.30, 0.20)
	ground.material_override = gmat
	world.add_child(ground)
	var rival: Node = load("res://game/rival.gd").new()
	rival.setup("Nyx", Color(0.55, 0.6, 0.9), "phantom", 0)
	world.add_child(rival)
	var cam := Camera3D.new()
	world.add_child(cam)
	await process_frame
	rival.set_physics_process(false)
	rival.brain.enabled = false
	rival.global_position = Vector3.ZERO
	rival.set_meta("level", 7)
	rival.health = 65.0
	cam.position = Vector3(0, 1.7, -4.2)
	cam.look_at_from_position(cam.position, Vector3(0, 1.15, 0))
	cam.fov = 50.0
	cam.current = true
	rival.refresh_label()
	for i in 12:
		await process_frame
		rival.refresh_label()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/rival_level_badge.png")
	print("SHOT docs/shots/rival_level_badge.png")
	quit(0)

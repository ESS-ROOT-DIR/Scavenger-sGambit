extends SceneTree
## Round seventy-one eyes: Lilith red dress black
## trim, black cape, front and back enlarged.
## xvfb-run godot --resolution 1600x720 -s tests/round71_gaps_shot.gd
const ActorSkin := preload("res://game/actor_skin.gd")

func _init() -> void:
	root.size = Vector2i(1600, 720)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.10, 0.08, 0.16)
	environment.ambient_light_source = \
		Environment.AMBIENT_SOURCE_COLOR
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
	plane.size = Vector2(12, 8)
	ground.mesh = plane
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.22, 0.30, 0.20)
	ground.material_override = gmat
	world.add_child(ground)
	# Front left, back right so cape reads.
	for i in 2:
		var visual := Node3D.new()
		visual.position = Vector3(-0.85 + i * 1.7, 0.85, 0)
		visual.rotation.y = PI if i == 0 else 0.0
		world.add_child(visual)
		ActorSkin.apply(visual, "phantom", "medium")
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.35, -3.4)
	cam.look_at_from_position(cam.position, Vector3(0, 0.95, 0))
	cam.fov = 50.0
	world.add_child(cam)
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round71_lilith.png")
	print("SHOT docs/shots/round71_lilith.png")
	quit(0)

extends SceneTree
## Round eighty-seven eyes: stag / fawn / boar beside
## beast and rabbit, front three-quarter and side, so
## antlers, spots, tusks and ridge read against the
## skins they used to wear.
## xvfb-run godot --resolution 1600x900 -s tests/round87_animals_shot.gd
const Creature := preload("res://game/creature.gd")

func _init() -> void:
	await process_frame
	root.size = Vector2i(1600, 900)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.45, 0.62, 0.78)
	environment.ambient_light_source = \
		Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.85, 0.88, 0.9)
	environment.ambient_light_energy = 0.75
	env.environment = environment
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.15
	world.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(16, 10)
	ground.mesh = plane
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.3, 0.45, 0.24)
	ground.material_override = gmat
	world.add_child(ground)
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(16, 0.2, 10)
	floor_shape.shape = floor_box
	floor_shape.position.y = -0.1
	floor_body.add_child(floor_shape)
	world.add_child(floor_body)
	# Two rows: three-quarter front, then side profile.
	var kinds := ["rabbit", "beast", "boar", "fawn", "stag"]
	for row in 2:
		for i in kinds.size():
			var c: Node3D = Creature.new()
			c.setup(kinds[i])
			c.position = Vector3(-5.2 + i * 2.6, 0.0,
				-1.6 + row * 3.2)
			c.rotation.y = 0.6 if row == 0 else PI * 0.5
			if c.brain:
				c.brain.enabled = false
			world.add_child(c)
			# No physics floor in the shot scene:
			# freeze the motor or they fall through.
			c.set_physics_process(false)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 2.8, -10.5)
	cam.look_at_from_position(cam.position,
		Vector3(0, 0.9, 0.4))
	cam.fov = 46.0
	world.add_child(cam)
	for i in 16:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round87_animals.png")
	print("SHOT docs/shots/round87_animals.png")
	quit(0)

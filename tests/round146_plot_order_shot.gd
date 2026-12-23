extends SceneTree
## Round 146 eyes (Micheal 2026-12-23): bare vs
## ready-to-plant vs planted dry vs watered, plus
## ready with fertilizer stones, enlarged enough
## to verify the state reads at farm distance.
## xvfb-run godot --resolution 2400x1350 -s tests/round146_plot_order_shot.gd
## Saves docs/shots/round146_plot_order.png

const Plots := preload("res://game/plot_stage_visuals.gd")
const Textures := preload("res://addons/skins/textures.gd")

func _init() -> void:
	Textures.set_quality("best")
	var world := Node3D.new()
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -32, 0)
	sun.light_energy = 1.15
	world.add_child(sun)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.55, 0.75, 0.92)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.75, 0.82, 0.9)
	environment.ambient_light_energy = 0.65
	env.environment = environment
	world.add_child(env)
	var ground := MeshInstance3D.new()
	var ground_mesh := BoxMesh.new()
	ground_mesh.size = Vector3(18, 0.2, 10)
	ground.mesh = ground_mesh
	ground.material_override = Textures.material(
		"grass", Color(0.42, 0.72, 0.36), 0.8)
	ground.position = Vector3(0, -0.1, 0)
	world.add_child(ground)
	var stages := ["empty", "prepared", "prepared",
		"seeded", "watered"]
	var names := ["BARE", "READY TO PLANT", "READY + FERTILIZER",
		"PLANTED DRY", "WATERED"]
	for c in stages.size():
		var x := -5.6 + float(c) * 2.8
		Plots.build(world, stages[c], Vector3(x, 0, 0), "herb")
		if c == 2:
			# Fertilizer stones as farm.gd scatters
			# them: white, bright against dark soil.
			var rng := RandomNumberGenerator.new()
			rng.seed = 9100
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(1.0, 0.99, 0.95)
			mat.emission_enabled = true
			mat.emission = Color(0.9, 0.88, 0.8)
			mat.emission_energy_multiplier = 0.35
			for n in 9:
				var stone := MeshInstance3D.new()
				var ball := SphereMesh.new()
				ball.radius = rng.randf_range(0.09, 0.14)
				ball.height = ball.radius * 1.2
				stone.mesh = ball
				stone.material_override = mat
				stone.position = Vector3(
					x + rng.randf_range(-0.55, 0.55), 0.5,
					rng.randf_range(-0.55, 0.55))
				world.add_child(stone)
		var label := Label3D.new()
		label.text = names[c]
		label.font_size = 56
		label.pixel_size = 0.005
		label.modulate = Color(1, 0.95, 0.7)
		label.outline_size = 12
		label.outline_modulate = Color(0.12, 0.2, 0.12)
		label.position = Vector3(x, 1.7, 0)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		world.add_child(label)
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.fov = 50.0
	camera.look_at_from_position(
		Vector3(0, 5.6, 7.6), Vector3(0, 0.1, -0.3))
	for i in 90:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/round146_plot_order.png")
	print("ROUND146 PLOT ORDER SHOT saved ", img.get_size())
	quit(0)

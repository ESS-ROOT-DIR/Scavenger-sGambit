extends SceneTree
## Plot stages screenshot: all five stages in a row, labeled.
## xvfb-run godot --resolution 1600x900 -s tests/plot_stages_shot.gd
## Saves tests/shots/plot_stages.png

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
	ground_mesh.size = Vector3(16, 0.2, 7)
	ground.mesh = ground_mesh
	ground.material_override = Textures.material(
		"grass", Color(0.42, 0.72, 0.36), 0.8)
	ground.position = Vector3(0, -0.1, 0)
	world.add_child(ground)
	var labels := ["EMPTY", "SEEDED", "WATERED", "HALF GROWN", "FULL GROWN"]
	for i in Plots.STAGES.size():
		var x := -6.4 + float(i) * 3.2
		Plots.build(world, Plots.STAGES[i], Vector3(x, 0, 0))
		var label := Label3D.new()
		label.text = labels[i]
		label.font_size = 72
		label.pixel_size = 0.006
		label.modulate = Color(1, 1, 1)
		label.outline_size = 12
		label.outline_modulate = Color(0.12, 0.2, 0.12)
		label.position = Vector3(x, 2.55, 0)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		world.add_child(label)
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.look_at_from_position(Vector3(0, 5.6, 10.5), Vector3(0, 0.5, 0))
	for i in 90:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://tests/shots/plot_stages.png")
	print("PLOT STAGES SHOT saved ", img.get_size())
	quit(0)

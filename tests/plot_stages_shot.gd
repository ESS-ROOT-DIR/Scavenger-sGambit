extends SceneTree
## Crop growth stages screenshot: every crop kind across
## watered / half / full, labeled (Micheal 2026-12-19:
## realistic stages, not reskins, eyes on).
## xvfb-run godot --resolution 2400x1350 -s tests/plot_stages_shot.gd
## Saves docs/shots/crop_growth_stages.png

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
	ground_mesh.size = Vector3(14, 0.2, 22)
	ground.mesh = ground_mesh
	ground.material_override = Textures.material(
		"grass", Color(0.42, 0.72, 0.36), 0.8)
	ground.position = Vector3(0, -0.1, 0)
	world.add_child(ground)
	var kinds := ["gold_wheat", "ember_pepper", "herb",
		"swift_mint", "frost_mint", "shadow_cap"]
	var names := ["WHEAT", "PEPPER", "HERB", "SWIFT MINT",
		"FROST MINT", "SHADOW CAP"]
	var stages := ["watered", "half", "full"]
	for r in kinds.size():
		var z := -7.5 + float(r) * 3.0
		for c in stages.size():
			var x := -3.4 + float(c) * 3.4
			Plots.build(world, stages[c], Vector3(x, 0, z), kinds[r])
		var label := Label3D.new()
		label.text = names[r]
		label.font_size = 80
		label.pixel_size = 0.006
		label.modulate = Color(1, 1, 1)
		label.outline_size = 12
		label.outline_modulate = Color(0.12, 0.2, 0.12)
		label.position = Vector3(-6.2, 1.1, z)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		world.add_child(label)
	for c in stages.size():
		var label := Label3D.new()
		label.text = stages[c].to_upper()
		label.font_size = 80
		label.pixel_size = 0.006
		label.modulate = Color(1, 0.95, 0.7)
		label.outline_size = 12
		label.outline_modulate = Color(0.12, 0.2, 0.12)
		label.position = Vector3(-3.4 + float(c) * 3.4, 2.6, -9.2)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		world.add_child(label)
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.fov = 55.0
	camera.look_at_from_position(Vector3(0, 10.6, 13.0), Vector3(0, 0.2, -0.4))
	for i in 90:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/crop_growth_stages.png")
	img.save_png("res://tests/shots/plot_stages.png")
	print("CROP STAGES SHOT saved ", img.get_size())
	quit(0)

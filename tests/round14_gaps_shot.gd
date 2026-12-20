extends SceneTree
## Round fourteen eyes-on: live crop art after the
## duplicate builder was removed from farm_visuals.
## Front row all five stages (herb), back row all six
## kinds full grown. plot_stage_visuals sole owner.
## Phone aspect.
## xvfb-run godot --resolution 1280x720 -s tests/round14_gaps_shot.gd
const PlotStages := preload(
	"res://game/plot_stage_visuals.gd")
const Textures := preload("res://addons/skins/textures.gd")

func _init() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.35, 0.6, 0.95)
	sky_mat.sky_horizon_color = Color(0.8, 0.9, 1.0)
	sky_mat.ground_bottom_color = Color(0.25, 0.4, 0.2)
	sky_mat.ground_horizon_color = Color(0.8, 0.9, 1.0)
	sky.sky_material = sky_mat
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = \
		Environment.AMBIENT_SOURCE_SKY
	env.environment = environment
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.shadow_enabled = true
	world.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 30)
	ground.mesh = plane
	ground.material_override = Textures.material(
		"grass", Color(0.32, 0.62, 0.28), 0.9)
	world.add_child(ground)
	var stages := ["empty", "seeded", "watered", "half", "full"]
	for i in stages.size():
		PlotStages.build(world, stages[i],
			Vector3(-4.4 + float(i) * 2.2, 0, 1.6), "herb")
	var kinds := ["herb", "swift_mint", "frost_mint",
		"gold_wheat", "ember_pepper", "shadow_cap"]
	for i in kinds.size():
		PlotStages.build(world, "full",
			Vector3(-5.5 + float(i) * 2.2, 0, -1.8), kinds[i])
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.look_at_from_position(Vector3(0, 5.2, 8.6),
		Vector3(0, 0.4, -0.4))
	cam.fov = 55.0
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/round14_gaps.png")
	print("ROUND14 SHOT ", img.get_size(),
		" stages=", stages.size(), " kinds=", kinds.size())
	quit(0)

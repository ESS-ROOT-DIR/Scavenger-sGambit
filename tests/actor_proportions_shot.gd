extends SceneTree
## Direct reference: farm PC, the same person wearing a
## match mantle, and a rival, all through the one
## ActorSkin seam. Original character size, broader body,
## shoulders, and hips, shorter legs, same across board.
## xvfb-run godot --resolution 1280x720 \
##   -s tests/actor_proportions_shot.gd
const ActorSkin := preload("res://game/actor_skin.gd")
const Vessel := preload("res://game/vessel.gd")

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
	environment.ambient_light_energy = 0.8
	env.environment = environment
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.1
	world.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(16, 10)
	ground.mesh = plane
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.22, 0.30, 0.20)
	ground.material_override = gmat
	world.add_child(ground)
	# Camera looks down +Z, so screen-left is +X: farm PC
	# left, match mantle center, rival right.
	var rows := [
		[1.7, "Farm PC", Vessel.farm_data({}), "medium"],
		[0.0, "Match", Vessel.mantle_data({}, "shield"),
			"medium"],
		[-1.7, "Rival", Vessel.mantle_data(
			Vessel.rival_vessel("Nyx"), "phantom"), "low"],
	]
	for row in rows:
		var visual := Node3D.new()
		visual.position = Vector3(row[0], 0.85, 0)
		world.add_child(visual)
		ActorSkin.apply_data(visual, row[2], row[3])
		var label := Label3D.new()
		label.text = row[1]
		label.font_size = 64
		label.pixel_size = 0.004
		label.position = Vector3(row[0], 2.35, 0)
		label.modulate = Color(1.0, 0.82, 0.35)
		label.outline_size = 12
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		world.add_child(label)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.35, -5.4)
	cam.look_at_from_position(cam.position, Vector3(0, 0.85, 0))
	cam.fov = 50.0
	world.add_child(cam)
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/actor_proportions.png")
	print("SHOT docs/shots/actor_proportions.png")
	quit(0)

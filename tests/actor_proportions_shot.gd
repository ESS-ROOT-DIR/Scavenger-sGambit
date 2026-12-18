extends SceneTree
## Scale reference (Micheal, 2026-12-18): actors sized
## to the door, mailbox, and plot. Left: farm PC beside
## the mailbox at true farm dimensions (post 1.0 m, box
## top 1.43 m). Center: match mantle in the hut door
## gap (2.2 m wide, wall 3.6 m). Right: rival beside
## the 1.4 m plot bed and 1.0 m fence. All bodies
## through the one ActorSkin seam at creator scale.
## xvfb-run godot --resolution 1280x720 \
##   -s tests/actor_proportions_shot.gd
const ActorSkin := preload("res://game/actor_skin.gd")
const Vessel := preload("res://game/vessel.gd")
const FarmVisuals := preload("res://game/farm_visuals.gd")

func _box(parent: Node3D, size: Vector3, at: Vector3,
		color: Color) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mi.material_override = mat
	mi.position = at
	parent.add_child(mi)

func _label(parent: Node3D, text: String, at: Vector3) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.pixel_size = 0.004
	label.position = at
	label.modulate = Color(1.0, 0.82, 0.35)
	label.outline_size = 12
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(label)

func _actor(parent: Node3D, x: float, data: Dictionary,
		tier: String) -> void:
	var visual := Node3D.new()
	visual.position = Vector3(x, 0.85, 0)
	parent.add_child(visual)
	ActorSkin.apply_data(visual, data, tier)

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
	plane.size = Vector2(24, 12)
	ground.mesh = plane
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.22, 0.30, 0.20)
	ground.material_override = gmat
	world.add_child(ground)
	# Camera looks down +Z, so screen-left is +X.
	# Left station (+X): mailbox true size, farm PC beside.
	_box(world, Vector3(0.18, 1.0, 0.18),
		Vector3(5.1, 0.5, 0), Color(0.45, 0.3, 0.18))
	_box(world, Vector3(0.9, 0.55, 0.6),
		Vector3(5.1, 1.15, 0), Color(0.85, 0.2, 0.15))
	_actor(world, 4.0, Vessel.farm_data({}), "medium")
	_label(world, "Mailbox 1.43", Vector3(4.55, 2.5, 0))
	# Center: hut door gap 2.2 wide under 3.6 wall, roof
	# slab on top, match mantle standing in the door.
	for side in [-1.0, 1.0]:
		_box(world, Vector3(1.6, 3.6, 0.45),
			Vector3(side * 1.9, 1.8, 0.35),
			Color(0.55, 0.52, 0.48))
	_box(world, Vector3(5.4, 0.3, 1.6),
		Vector3(0, 3.75, 0.35), Color(0.35, 0.25, 0.18))
	_actor(world, 0.0, Vessel.mantle_data({}, "shield"),
		"medium")
	_label(world, "Door 2.2 x 3.6", Vector3(0, 4.35, 0))
	# Right station (-X): plot bed 1.4, fence behind,
	# rival beside the plot.
	var bed: Node3D = FarmVisuals.build_plot_bed()
	bed.position = Vector3(-5.0, 0, 0.3)
	world.add_child(bed)
	for i in 5:
		_box(world, Vector3(0.14, 1.0, 0.14),
			Vector3(-6.6 + float(i) * 0.8, 0.5, 1.15),
			Color(0.85, 0.8, 0.7))
	for rail_y in [0.45, 0.85]:
		_box(world, Vector3(3.4, 0.07, 0.06),
			Vector3(-5.0, rail_y, 1.15),
			Color(0.8, 0.75, 0.65))
	_actor(world, -3.8, Vessel.mantle_data(
		Vessel.rival_vessel("Nyx"), "phantom"), "low")
	_label(world, "Plot 1.4 Fence 1.0", Vector3(-4.6, 2.5, 0))
	var cam := Camera3D.new()
	cam.position = Vector3(0, 2.1, -10.5)
	cam.look_at_from_position(cam.position, Vector3(0, 1.45, 0))
	cam.fov = 50.0
	world.add_child(cam)
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/actor_proportions.png")
	print("SHOT docs/shots/actor_proportions.png")
	quit(0)

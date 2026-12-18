extends SceneTree
## Side view gait bands: idle / walk / jog / sprint, same
## Atlas body mid-stride, knees bending deeper per gate.
## xvfb-run godot --resolution 1280x720 -s tests/gait_knees_shot.gd
const ActorSkin := preload("res://game/actor_skin.gd")
const LimbAnim := preload("res://addons/anim/limb_anim.gd")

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
	var bands := [["IDLE", 0.0], ["WALK 2", 2.0],
		["JOG 4.8", 4.8], ["SPRINT 6.5", 6.5]]
	for i in bands.size():
		var visual := Node3D.new()
		visual.position = Vector3(3.3 - i * 2.2, 0.85, 0)
		visual.rotation.y = -PI * 0.5  # face left, side profile
		world.add_child(visual)
		var body := ActorSkin.apply(visual, "climber", "medium")
		var anim: Node = LimbAnim.new()
		anim.rig = body
		world.add_child(anim)
		anim._capture_rig_base()
		anim.pose(float(bands[i][1]), 0.35, "punch", 1.0,
			false, false)
		var label := Label3D.new()
		label.text = str(bands[i][0])
		label.font_size = 64
		label.pixel_size = 0.004
		label.position = Vector3(visual.position.x, 2.6, 0)
		label.modulate = Color(1.0, 0.82, 0.35)
		label.outline_size = 12
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		world.add_child(label)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.4, -6.2)
	cam.look_at_from_position(cam.position, Vector3(0, 1.0, 0))
	cam.fov = 55.0
	world.add_child(cam)
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/gait_knees.png")
	print("SHOT docs/shots/gait_knees.png")
	quit(0)

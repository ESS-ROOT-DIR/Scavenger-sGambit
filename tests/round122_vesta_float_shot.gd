extends SceneTree
## Round one hundred twenty-two eyes: Vesta ascension
## gold bubble wrapping her in the air, princess
## float sway at two phases.
## xvfb-run godot --resolution 2400x1080 \
##   -s tests/round122_vesta_float_shot.gd
func _figure(at: Vector3, phase: float) -> void:
	var Vessel = load("res://game/vessel.gd")
	var Skin = load("res://game/actor_skin.gd")
	var visual := CharacterBody3D.new()
	visual.position = at
	visual.rotation.y = PI + 0.35
	root.add_child(visual)
	var rig: Node3D = Skin.apply_data(visual,
		Vessel.mantle_data({}, "healer"), "medium", "healer")
	var anim = load("res://addons/anim/limb_anim.gd").new()
	anim.rig = rig
	anim.body = visual
	anim._idle_phase = phase
	anim.pose(0.0, 0.0, "staff_thrust", 1.0, false, true,
		false, false, "princess_float", "healer")
	var bubble := MeshInstance3D.new()
	var bs := SphereMesh.new()
	bs.radius = 1.25
	bs.height = 2.5
	bubble.mesh = bs
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(1.0, 0.72, 0.12, 0.22)
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bubble.material_override = bm
	bubble.position = Vector3(0, 0.95, 0)
	visual.add_child(bubble)
func _init() -> void:
	root.size = Vector2i(2400, 1080)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.6, 5.2)
	cam.look_at(Vector3(0, 1.1, 0))
	root.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -30, 0)
	root.add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.16, 0.2, 0.3)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.75, 0.85)
	e.ambient_light_energy = 0.9
	env.environment = e
	root.add_child(env)
	_figure(Vector3(-1.35, 0.35, 0), 0.4)
	_figure(Vector3(1.35, 0.35, 0), 1.8)
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round122_vesta_float.png")
	print("SHOT docs/shots/round122_vesta_float.png")
	quit(0)

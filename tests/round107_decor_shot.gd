extends SceneTree
## Round one hundred seven eyes: first four premium
## decorations Micheal bought, sexy art lineup.
## xvfb-run godot --resolution 2400x1080 \
##   -s tests/round107_decor_shot.gd
const Decor := preload(
	"res://addons/premium_decorations/premium_decorations.gd")
func _init() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(2400, 1080)
	var scene := Node3D.new()
	root.add_child(scene)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.45, 0.68, 0.9)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.8, 0.9)
	e.ambient_light_energy = 0.75
	env.environment = e
	scene.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	scene.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 24)
	ground.mesh = plane
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.30, 0.52, 0.27)
	ground.material_override = gm
	scene.add_child(ground)
	var ids := ["stone_lantern", "flower_arch",
		"koi_statue", "crystal_garden",
		"golden_scarecrow", "vine_gem_gate"]
	for i in ids.size():
		var prop: Node3D = Decor.build(ids[i])
		prop.position = Vector3(-7.5 + float(i) * 3.0, 0,
			0 if i < 4 else -1.2)
		prop.rotation.y = [0.25, 0.0, -0.35, 0.15,
			0.2, 0.0][i]
		scene.add_child(prop)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 2.7, 9.6)
	scene.add_child(cam)
	cam.look_at(Vector3(0, 1.05, 0))
	for i in 25:
		await process_frame
		Decor.animate(scene, float(i) * 0.08)
	await RenderingServer.frame_post_draw
	var out := "res://docs/shots/round107_decorations.png"
	root.get_texture().get_image().save_png(out)
	print("SHOT ", out)
	quit()

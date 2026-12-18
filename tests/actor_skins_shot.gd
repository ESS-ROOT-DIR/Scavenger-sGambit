extends SceneTree
## In-game lineup: nine creator preset bodies as rivals wear
## them (low tier), plus the scoreboard rival card opened.
## xvfb-run godot --resolution 1280x720 -s tests/actor_skins_shot.gd
const ActorSkin := preload("res://game/actor_skin.gd")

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
	var order := ["shield", "archer", "climber", "bomber", "mage",
		"healer", "phantom", "monk", "starfall"]
	for i in order.size():
		var visual := Node3D.new()
		visual.position = Vector3(-6.8 + i * 1.7, 0.85, 0)
		world.add_child(visual)
		ActorSkin.apply(visual, order[i], "low")
		var label := Label3D.new()
		label.text = ActorSkin.preset_for(order[i]).capitalize()
		label.font_size = 64
		label.pixel_size = 0.004
		label.position = Vector3(visual.position.x, 2.45, 0)
		label.modulate = Color(1.0, 0.82, 0.35)
		label.outline_size = 12
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		world.add_child(label)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.6, -9.2)
	cam.look_at_from_position(cam.position, Vector3(0, 1.0, 0))
	cam.fov = 55.0
	world.add_child(cam)
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/actor_skins_lineup.png")
	print("SHOT docs/shots/actor_skins_lineup.png")
	quit(0)

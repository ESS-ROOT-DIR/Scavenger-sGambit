extends SceneTree
## Round one hundred thirteen eyes: Lilith horns/wings
## and Atlas rings/cape at follow-through peak, backs to
## camera so wings, cape, rings read.
## xvfb-run godot --resolution 2400x1080 \
##   -s tests/round113_anim_shot.gd
func _figure(archetype: String, at: Vector3, style: String) -> void:
	var Vessel = load("res://game/vessel.gd")
	var Skin = load("res://game/actor_skin.gd")
	var visual := CharacterBody3D.new()
	visual.position = at
	visual.rotation.y = PI
	root.add_child(visual)
	var rig: Node3D = Skin.apply_data(visual,
		Vessel.mantle_data({}, archetype), "medium", archetype)
	var anim = load("res://addons/anim/limb_anim.gd").new()
	anim.rig = rig
	anim.body = visual
	anim._idle_phase = 1.2
	anim.pose(0.0, 0.0, style, 0.75, false, false, false,
		false, "", archetype)
func _init() -> void:
	root.size = Vector2i(2400, 1080)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.5, 4.6)
	cam.look_at(Vector3(0, 1.0, 0))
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
	_figure("phantom", Vector3(-1.1, 0, 0), "stab")
	_figure("shield", Vector3(1.1, 0, 0), "chop")
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round113_followthrough.png")
	print("SHOT docs/shots/round113_followthrough.png")
	quit(0)

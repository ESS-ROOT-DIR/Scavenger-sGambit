extends SceneTree
## Round forty-three eyes: nemesis mirror wearing the
## player's custom vessel beside the player farm body.
## xvfb-run godot --resolution 2400x1080 -s
## tests/round43_gaps_shot.gd
const Vessel := preload("res://game/vessel.gd")
const ActorSkin := preload("res://game/actor_skin.gd")

func _init() -> void:
	root.size = Vector2i(2400, 1080)
	var world := Node3D.new()
	root.add_child(world)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.6, 5.2)
	world.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3(0, 1.1, 0))
	cam.current = true
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	world.add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.45, 0.65, 0.85)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.85, 0.9)
	e.ambient_light_energy = 0.7
	env.environment = e
	world.add_child(env)
	var made := Vessel.look_data("female_weaver")
	made["name"] = "MirrorMe"
	made["skin"]["tone"] = "3b2417"
	made["hair"]["style"] = "braid"
	made["hair"]["color"] = "c03048"
	made["outfit"]["primary"] = "123abc"
	made["outfit"]["secondary"] = "456def"
	made["outfit"]["trim"] = "fed321"
	made = Vessel.vessel_of(made)
	# Player farm body left, nemesis mirror right.
	var holder := Node3D.new()
	holder.position = Vector3(-1.1, 0.85, 0)
	world.add_child(holder)
	ActorSkin.apply_data(holder, Vessel.farm_data(made),
		"medium", "vessel")
	var rival: Node = load("res://game/rival.gd").new()
	rival.setup("Nyx", Color(0.55, 0.6, 0.9), "phantom", 0)
	rival.position = Vector3(1.1, 0, 0)
	world.add_child(rival)
	await process_frame
	rival.become_mirror(made, "phantom")
	rival.set_physics_process(false)
	rival.set_process(false)
	# Wolf pack flanking the nemesis.
	for i in 3:
		var wolf: Node3D = load(
			"res://game/creature.gd").new()
		wolf.setup("wolf")
		wolf.position = Vector3(2.4 + float(i) * 1.2,
			0, -1.2 - float(i) * 0.4)
		wolf.rotation.y = 0.7
		world.add_child(wolf)
		wolf.set_physics_process(false)
		wolf.set_process(false)
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round43_nemesis_mirror.png")
	print("SHOT round43_nemesis_mirror")
	# Class card relics: seed earned, open Classes.
	world.queue_free()
	await process_frame
	var hub: Node = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	hub._meta.record_class_relic("shield", "glass_cannon")
	hub._meta.record_class_relic("shield", "crimson_aegis")
	hub._meta.record_class_relic("shield", "blink_strike")
	hub._toggle_classes()
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round43_class_relics.png")
	print("SHOT round43_class_relics")
	quit(0)

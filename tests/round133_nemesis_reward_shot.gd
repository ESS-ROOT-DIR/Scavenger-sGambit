extends SceneTree
## Round one hundred thirty-three / thirty-four
## eyes: Nemesis Reward plain labels with the
## Bat down toast clear above the panel, and the
## pre-prestige mirror in player skin beside the
## player farm body, no class skin.
## xvfb-run godot --resolution 2400x1080 -s
## tests/round133_nemesis_reward_shot.gd
const Vessel := preload("res://game/vessel.gd")
const ActorSkin := preload("res://game/actor_skin.gd")
func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
func _init() -> void:
	root.size = Vector2i(2400, 1080)
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 0
	main._meta.victories = 1
	main._meta.victories_by_difficulty = {"3": 1}
	main._meta.classes_won = ["shield"]
	main._meta.nightmare_nemesis_wins = 1
	main._meta.rival_state = {
		"Iris": {"disposition": "friendly",
			"friendship": 800},
		"Mara": {"disposition": "nemesis",
			"friendship": 0},
		"Vex": {"disposition": "enemy",
			"friendship": 0},
		"Orin": {"disposition": "enemy",
			"friendship": 0}}
	main._meta.season_week = main._meta.week_key_now()
	main._meta.nemesis_reward_week = ""
	main._meta.kept_relics_by_class = {
		"shield": {"id": "glass_cannon", "level": 2}}
	main._meta.relic_upgrade_week = ""
	main._meta.owned_cartridges = []
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	main.act = 3
	main._open_panel("Nemesis", "nemesis_choice")
	main._face_nemesis()
	var nemesis: Node3D = main._rivals[1]
	nemesis.health_node.last_attacker = main._player
	main._on_rival_died(nemesis)
	main._started = true
	main._revealed = true
	main._run_over = false
	main._show_toast(
		"Bat down. +Bat Wing x1 +meat +1 shards")
	# Ambient touch config on the VM sits over the
	# panel; hide cluster + pause for label eyes.
	main._touch.visible = false
	main._pause_btn.visible = false
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round133_nemesis_reward.png")
	print("SHOT round133_nemesis_reward")
	main.queue_free()
	await process_frame
	# Mirror beside player farm body.
	var world := Node3D.new()
	root.add_child(world)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.6, 5.2)
	world.add_child(cam)
	cam.look_at_from_position(cam.position,
		Vector3(0, 1.1, 0))
	cam.current = true
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	world.add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.45, 0.65, 0.85)
	e.ambient_light_source = \
		Environment.AMBIENT_SOURCE_COLOR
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
	var holder := Node3D.new()
	holder.position = Vector3(-1.1, 0.85, 0)
	world.add_child(holder)
	ActorSkin.apply_data(holder,
		Vessel.farm_data(made), "medium", "vessel")
	var rival: Node = load("res://game/rival.gd").new()
	rival.setup("Nyx", Color(0.55, 0.6, 0.9),
		"phantom", 0)
	rival.position = Vector3(1.1, 0, 0)
	world.add_child(rival)
	await process_frame
	rival.become_mirror(made, "phantom")
	rival.set_physics_process(false)
	rival.set_process(false)
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round134_mirror_skin.png")
	print("SHOT round134_mirror_skin")
	quit(0)

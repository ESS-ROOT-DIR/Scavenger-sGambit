extends SceneTree
## Round thirty-seven eyes: shadow bat red black trim no HP bar.
const Creature := preload("res://game/creature.gd")
func _init() -> void:
	root.size = Vector2i(1280, 720)
	var world := Node3D.new(); root.add_child(world)
	var cam := Camera3D.new(); cam.position = Vector3(0, 1.4, 3.2)
	world.add_child(cam); cam.look_at_from_position(Vector3(0, 1.4, 3.2), Vector3(0, 1.0, 0))
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, -30, 0)
	world.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new(); plane.size = Vector2(20, 20); ground.mesh = plane
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.25, 0.45, 0.25)
	ground.material_override = gm; world.add_child(ground)
	var bat = Creature.new(); bat.setup("shadow_bat")
	bat.position = Vector3(-1.2, 0.45, 0); world.add_child(bat)
	var wild = Creature.new(); wild.setup("bat")
	wild.position = Vector3(1.2, 0.45, 0); world.add_child(wild)
	for i in 20: await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/round37_shadow_bat.png")
	print("SHOT round37 ", img.get_size())
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	for i in 30: await process_frame
	main._meta.record_class_relic(main._class_id, "glass_cannon")
	main._meta.record_class_relic(main._class_id, "blood_pact")
	main._run_relics = []
	main._started = true
	main._revealed = true
	main._panel.visible = false
	main._panel_id = ""
	main._toggle_craft_panel()
	main._panel.visible = true
	main._panel.z_index = 100
	for n in main.find_children("*", "Label", true, false):
		if n.text.begins_with("Loading"): n.get_parent().visible = false
	for i in 10: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://docs/shots/round37_relics.png")
	print("SHOT round37 relics ", main._owned_relic_titles())
	quit(0)

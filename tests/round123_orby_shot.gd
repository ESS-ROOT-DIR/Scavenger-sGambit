extends SceneTree
## Round 123 eyes: Wheatley expressions.
func _init() -> void:
	root.size = Vector2i(2400, 1080)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.5, 4.6)
	root.add_child(cam)
	cam.look_at(Vector3(0, 1.3, 0))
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
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.visible = false
	for c in main.get_children():
		if c is CanvasLayer:
			c.visible = false
	main.process_mode = Node.PROCESS_MODE_DISABLED
	var events := ["danger", "shoot", "kill"]
	for i in 3:
		var orby: Node3D = main._make_companion_familiar("orby")
		orby.position = Vector3(-2.2 + i * 2.2, 1.35, 0)
		orby.rotation.y = PI
		orby.scale = Vector3.ONE * 1.7
		root.add_child(orby)
		var bubble := orby.get_node_or_null("OrbyBubble") as Label3D
		if bubble:
			bubble.text = ["Beep?!", "Pew!", "BEEP! Got one!"][i]
			bubble.visible = true
		main._orby_express(orby, events[i])
		main._orby_lids(orby, 0.0)
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round123_orby_expressions.png")
	print("SHOT")
	quit(0)

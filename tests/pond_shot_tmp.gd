extends SceneTree
func _init() -> void:
	_run()
func _shot(farm, name: String) -> void:
	for i in 20:
		await process_frame
	var img := root.get_texture().get_image()
	img.save_png("/home/hatch/workspace/your_files/" + name)
func _run() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	var pier: Dictionary = farm.layout["pier"]
	var at: Vector2 = pier["landing"] + pier["dir"] * 3.0
	farm.player.position = Vector3(at.x, 0.0, at.y)
	farm.pond.bait_stock.apply_parsed({"stock": {"worm": 5}})
	farm._on_button("Use")
	farm._apply_pond(farm.pond.tick(600.0))
	farm._on_button("Use")
	farm.cam_dist = 4.5
	for entry in [[0.0, "pole_angle_a.png"], [1.57, "pole_angle_b.png"],
			[-1.57, "pole_angle_c.png"], [3.14, "pole_angle_d.png"]]:
		farm.cam_yaw = entry[0]
		await _shot(farm, entry[1])
	var stack: Array = [farm.player]
	while not stack.is_empty():
		var n = stack.pop_back()
		if n is Node3D and ("Arm" in n.name or "Hand" in n.name):
			print("NODE ", n.name, " global=", n.global_position)
		for c in n.get_children():
			stack.append(c)
	for arm_name in ["ArmL", "ArmR"]:
		var arm = farm.player.find_child(arm_name, true, false)
		print(arm_name, " pos=", arm.global_position if arm else null,
			" rot=", arm.rotation if arm else null)
	print("player=", farm.player.position, " yaw=", farm.player.facing_yaw,
		" tool=", farm.tool.position, " toolrot=", farm.tool.rotation)
	quit(0)

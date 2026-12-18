extends SceneTree
func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	farm.meta.has_home_pc = true
	farm.farm_pc.acquire()
	farm.touch.stick = Vector2(0, -1)
	var max_swing := 0.0
	for i in 120:
		await physics_frame
		var rig = farm.player.get_node_or_null("LimbAnim")
		if rig and rig.rig:
			var arm = rig.rig.get_node_or_null("ArmL")
			if arm:
				max_swing = maxf(max_swing, absf(arm.rotation.x))
	print("WALK max_arm_swing=", max_swing, " moved=", farm.player.position)
	quit(0 if max_swing > 0.2 else 1)

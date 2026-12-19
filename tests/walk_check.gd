extends SceneTree
## Farm walk gait check: stick walk swings the arm.
## Creator rig joints live under Character/Rig; find
## ArmL recursively, not as a direct LimbAnim child.

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	farm.meta.has_home_pc = true
	farm.farm_pc.acquire()
	farm.touch.stick = Vector2(0, -1)
	var start: Vector3 = farm.player.position
	var max_swing := 0.0
	for i in 120:
		await physics_frame
		var arm = farm.player.find_child("ArmL", true, false)
		if arm:
			max_swing = maxf(max_swing, absf(arm.rotation.x))
	print("WALK max_arm_swing=", max_swing,
		" moved=", farm.player.position)
	check("walk arm swings", max_swing > 0.2, max_swing)
	check("walk moves player",
		farm.player.position.distance_to(start) > 0.5,
		farm.player.position)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

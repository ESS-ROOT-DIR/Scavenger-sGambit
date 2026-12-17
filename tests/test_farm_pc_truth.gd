extends SceneTree
## Farm PC truth post-guard. Headless state only.
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	var pc = farm.farm_pc
	check(pc != null, "farm pc present")
	if pc == null:
		print("failures: ", failures + 1)
		quit(1)
		return
	# Far: Use PC hidden, label not BOOT.
	farm.player.position = Vector3(-30, 1, -30)
	pc._process(0.0)
	check(not pc._use_button.visible, "far Use PC hidden")
	check(farm._action_label() != "BOOT",
		"wrong-distance positive control not BOOT")
	# Near desk: Use PC visible, BOOT.
	farm.player.position = pc.to_global(pc.DESK) + Vector3(0.5, 0, 0)
	pc._process(0.0)
	check(pc._use_button.visible, "near desk Use PC visible")
	check(farm._action_label() == "BOOT", "near desk BOOT")
	# Open/close terminal, farm input live after.
	pc.open_terminal()
	await process_frame
	check(pc.mode == "terminal", "terminal opens")
	pc.back()
	await process_frame
	check(pc.mode == "farm", "terminal closes to farm")
	var touch = farm.touch
	touch.press_at(3, touch.buttons()["interact"][0])
	check(touch.interact_held, "farm input live after terminal")
	touch.lift(3)
	# Unowned launch refused.
	pc.free_play = false
	pc.owned_ids = []
	pc.launch_game("bubble_trappers")
	check(pc.mode != "boot" and pc.mode != "game", "unowned launch refused mode=" + pc.mode)
	print("failures: ", failures)
	quit(1 if failures else 0)

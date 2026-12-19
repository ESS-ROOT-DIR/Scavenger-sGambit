extends SceneTree
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1
func _init() -> void:
	root.size = Vector2i(1280, 720)
	var scene = load("res://game/farm.tscn").instantiate()
	root.add_child(scene)
	for i in 25:
		await process_frame
	# Direct launch unowned refused.
	scene.farm_pc.free_play = false
	scene.farm_pc.owned_ids = ["bubble_trappers"]
	scene.farm_pc.open_terminal()
	scene.farm_pc.launch_game("formation_strike")
	for i in 5:
		await process_frame
	check("unowned direct launch refused",
		scene.farm_pc.mode == "terminal",
		scene.farm_pc.mode)
	# Owned boots positive control.
	scene.farm_pc.launch_game("bubble_trappers")
	for i in 5:
		await process_frame
	check("owned launch boots",
		scene.farm_pc.mode == "boot", scene.farm_pc.mode)
	# Dev grant ripped out: all 8 playable boot via
	# farm_pc branches, none granted from farm.gd.
	var src := FileAccess.get_file_as_string(
		"res://game/farm_pc.gd")
	var farm_src := FileAccess.get_file_as_string(
		"res://game/farm.gd")
	for id in ["bubble_trappers", "formation_strike",
			"rockfall_blaster", "stack_chef",
			"serpent_trail", "brick_paddle",
			"paddle_duel", "river_crossing"]:
		check("playable, no dev grant " + id,
			id in src and id not in farm_src)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

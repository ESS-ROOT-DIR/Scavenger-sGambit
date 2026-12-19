extends SceneTree
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1
func tap(at: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.pressed = pressed
	e.position = at
	root.push_input(e, true) # local coords: stretch must not remap
func _init() -> void:
	root.size = Vector2i(1280, 720)
	var scene = load("res://game/farm.tscn").instantiate()
	root.add_child(scene)
	for i in 20:
		await process_frame
	for pair in [["formation_strike", "FormationFlagship"],
			["rockfall_blaster", "RockfallFlagship"]]:
		scene.farm_pc.open_terminal()
		scene.farm_pc.launch_game(pair[0])
		scene.farm_pc.get_node(
			"PcOverlay/CartridgeLoading").skip()
		scene.farm_pc.get_node(
			"PcOverlay/CartridgeLoading").skip()
		for i in 10:
			await process_frame
		var game = scene.farm_pc.get_node(
			"PcOverlay/" + pair[1])
		check(pair[0] + " flagship up", game.visible
			and scene.farm_pc.mode == "game")
		# Headless stretch-expand viewport is not 1280x720;
		# _press hit-tests against the real viewport rect.
		var btns: Dictionary = game._touch.buttons()
		var x0: float = game.state()["ship_x"]
		tap(btns["right"][0], true)
		for i in 20:
			await physics_frame
		tap(btns["right"][0], false)
		check(pair[0] + " touch right moves ship",
			float(game.state()["ship_x"]) > x0 + 20.0)
		tap(btns["a"][0], true)
		for i in 8:
			await physics_frame
		tap(btns["a"][0], false)
		check(pair[0] + " touch A fires",
			game.state()["bullets"].size() > 0)
		tap(btns["back"][0], true)
		for i in 5:
			await process_frame
		tap(btns["back"][0], false)
		check(pair[0] + " BACK exits DOS",
			scene.farm_pc.mode == "terminal")
		scene.farm_pc.back()
		for i in 5:
			await process_frame
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

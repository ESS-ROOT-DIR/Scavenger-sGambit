extends SceneTree
## Brick flagship in real farm: touch A serves, right
## moves paddle, BACK exits to DOS.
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
	root.push_input(e, true) # local coords: stretch transform must not remap the tap
func _init() -> void:
	root.size = Vector2i(1280, 720)
	var scene = load("res://game/farm.tscn").instantiate()
	root.add_child(scene)
	for i in 20:
		await process_frame
	scene.farm_pc.open_terminal()
	scene.farm_pc.launch_game("brick_paddle")
	scene.farm_pc.get_node(
		"PcOverlay/CartridgeLoading").skip()
	scene.farm_pc.get_node(
		"PcOverlay/CartridgeLoading").skip()
	for i in 10:
		await process_frame
	var brick = scene.farm_pc.get_node(
		"PcOverlay/BrickFlagship")
	check("brick flagship up", brick.visible
		and scene.farm_pc.mode == "game")
	check("serving at start", brick.state()["serving"])
	var btns: Dictionary = brick._touch.buttons() # live viewport (headless rect is not 1280x720)
	tap(btns["a"][0], true)
	for i in 8:
		await physics_frame
	tap(btns["a"][0], false)
	check("touch A serves", not brick.state()["serving"])
	var x0: float = brick.state()["paddle_x"]
	tap(btns["right"][0], true)
	for i in 25:
		await physics_frame
	tap(btns["right"][0], false)
	check("touch right moves paddle",
		float(brick.state()["paddle_x"]) > x0 + 20.0,
		[x0, brick.state()["paddle_x"]])
	tap(btns["back"][0], true)
	for i in 5:
		await process_frame
	tap(btns["back"][0], false)
	check("touch BACK exits to DOS",
		scene.farm_pc.mode == "terminal",
		scene.farm_pc.mode)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

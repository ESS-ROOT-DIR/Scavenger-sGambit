extends SceneTree
## Simulated touch each cartridge button in real farm:
## right moves, A blows, BACK exits to DOS.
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
	scene.farm_pc.launch_game("bubble_trappers")
	scene.farm_pc.get_node(
		"PcOverlay/CartridgeLoading").skip()
	scene.farm_pc.get_node(
		"PcOverlay/CartridgeLoading").skip()
	for i in 10:
		await process_frame
	var bubble = scene.farm_pc.get_node(
		"PcOverlay/BubbleFlagship")
	check("flagship up", bubble.visible
		and scene.farm_pc.mode == "game")
	var btns: Dictionary = bubble._touch.buttons() # live viewport (headless rect is not 1280x720)
	var x0: float = bubble.state()["players"][0]["pos"].x
	tap(btns["right"][0], true)
	for i in 3:
		await process_frame
	print("PLAYERS ", bubble.state()["players"])
	print("PAUSED ", bubble.paused, " FIN ",
		bubble.finished, " SESSION ", bubble._session)
	print("HELD ", bubble._touch._held,
		" btn ", btns["right"])
	for i in 30:
		await physics_frame
	tap(btns["right"][0], false)
	var x1: float = bubble.state()["players"][0]["pos"].x
	check("touch right moves player", x1 > x0 + 5.0,
		[x0, x1])
	var bubbles0: int = bubble.state()["bubbles"].size()
	tap(btns["a"][0], true)
	for i in 10:
		await physics_frame
	tap(btns["a"][0], false)
	check("touch A blows bubble",
		bubble.state()["bubbles"].size() > bubbles0,
		[bubbles0, bubble.state()["bubbles"].size()])
	tap(btns["back"][0], true)
	for i in 5:
		await process_frame
	tap(btns["back"][0], false)
	check("touch BACK exits to DOS",
		scene.farm_pc.mode == "terminal",
		scene.farm_pc.mode)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

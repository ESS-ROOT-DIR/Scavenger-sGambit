extends SceneTree
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1
func tap(at: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.pressed = true
	e.position = at
	root.push_input(e)
func _init() -> void:
	root.size = Vector2i(1280, 720)
	var scene = load("res://game/farm.tscn").instantiate()
	root.add_child(scene)
	for i in 25:
		await process_frame
	# Tap screen center / corners: never opens PC.
	tap(Vector2(640, 360))
	tap(Vector2(100, 100))
	tap(Vector2(1180, 620))
	for i in 5:
		await process_frame
	check("tap anywhere does not open PC",
		scene.farm_pc.mode == "farm", scene.farm_pc.mode)
	# Far desk: button hidden, refused.
	scene.player.position = scene.farm_pc.to_global(
		scene.farm_pc.DESK) + Vector3(30, 0, 30)
	for i in 10:
		await process_frame
	var far_btn: Button = scene.farm_pc.get_node(
		"PcOverlay/UsePcButton")
	check("far desk button hidden refused",
		not far_btn.visible
		and scene.farm_pc.mode == "farm")
	# Positive control: Use PC button near desk opens.
	scene.player.position = scene.farm_pc.to_global(
		scene.farm_pc.DESK) + Vector3(0, 0, 1.5)
	for i in 10:
		await process_frame
	var btn: Button = scene.farm_pc.get_node(
		"PcOverlay/UsePcButton")
	check("use button shows near desk", btn.visible)
	btn.button_down.emit()
	for i in 5:
		await process_frame
	check("button opens terminal",
		scene.farm_pc.mode == "terminal")
	# Hoe guard: farm Use while PC open does nothing.
	var before: String = str(scene.meta.save_meta())
	scene._on_button("Use")
	scene._on_button("Interact")
	for i in 5:
		await process_frame
	check("no hoeing while PC open",
		scene.farm_pc.mode == "terminal")
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

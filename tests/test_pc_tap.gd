extends SceneTree
## Simulated tap opens DOS in the real farm scene, with a
## fresh save state (has_home_pc false, no cartridges):
## the exact state Micheal's phone was in.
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
	for i in 20:
		await process_frame
	check("PC acquired by default in house",
		scene.farm_pc.acquired)
	check("free-play shelf until cartridges owned",
		scene.farm_pc.free_play)
	var layout = load("res://game/farm_layout.gd")
	var visuals = load("res://game/farm_visuals.gd")
	var at: Vector2 = layout.hut_at()
	var yaw: float = visuals.facing_toward(at, Vector2.ZERO)
	var local := Vector2(0.3, 1.9).rotated(yaw)
	scene.player.position = Vector3(at.x + local.x, 0.4,
		at.y + local.y)
	for i in 10:
		await process_frame
	var button: Button = scene.farm_pc.get_node(
		"PcOverlay/UsePcButton")
	check("Use PC button visible in house", button.visible,
		button.get_global_rect())
	# Simulated tap at button center through the viewport.
	var tap := InputEventScreenTouch.new()
	tap.index = 0
	tap.pressed = true
	tap.position = button.get_global_rect().get_center()
	print("BUTTON RECT ", button.get_global_rect(),
		" filter ", button.mouse_filter,
		" layer ", scene.farm_pc.get_node("PcOverlay").layer)
	root.push_input(tap, true) # local coords: headless viewport is not 1280x720, stretch must not remap the tap
	for i in 3:
		await process_frame
	var release := InputEventScreenTouch.new()
	release.index = 0
	release.pressed = false
	release.position = tap.position
	root.push_input(release, true)
	for i in 5:
		await process_frame
	check("simulated tap opens DOS terminal",
		scene.farm_pc.mode == "terminal",
		scene.farm_pc.mode)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

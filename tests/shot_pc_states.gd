extends SceneTree
## Eyes on every PC state: farm closed, DOS, loading,
## game, exit. Controller only in game.
func shot(name: String) -> void:
	for i in 12:
		await process_frame
	root.get_texture().get_image().save_png(
		"/tmp/pc_" + name + ".png")
	print("SHOT ", name)
func _init() -> void:
	root.size = Vector2i(1280, 720)
	var scene = load("res://game/farm.tscn").instantiate()
	root.add_child(scene)
	for i in 20:
		await process_frame
	var layout = load("res://game/farm_layout.gd")
	var visuals = load("res://game/farm_visuals.gd")
	var at: Vector2 = layout.hut_at()
	var yaw: float = visuals.facing_toward(at, Vector2.ZERO)
	var local := Vector2(0.3, 1.9).rotated(yaw)
	scene.player.position = Vector3(at.x + local.x, 0.4,
		at.y + local.y)
	await shot("1_farm_closed")
	scene.farm_pc.open_terminal()
	await shot("2_dos")
	scene.farm_pc.launch_game("bubble_trappers")
	await shot("3_loading")
	scene.farm_pc.get_node(
		"PcOverlay/CartridgeLoading").skip()
	scene.farm_pc.get_node(
		"PcOverlay/CartridgeLoading").skip()
	for i in 30:
		await process_frame
	await shot("4_game")
	scene.farm_pc.back()
	await shot("5_back_dos")
	scene.farm_pc.back()
	await shot("6_exit_farm")
	quit(0)

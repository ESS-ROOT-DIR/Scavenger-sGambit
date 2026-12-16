extends SceneTree
## Screenshot: farm house interior, player at PC desk.
##   xvfb-run godot --resolution 1280x720 -s tests/shot_house.gd
func _init() -> void:
	var scene = load("res://game/farm.tscn").instantiate()
	root.add_child(scene)
	for i in 30:
		await process_frame
	var hut: Vector2 = scene.get_script().get_script_constant_map().get("x", Vector2.ZERO) if false else Vector2.ZERO
	var layout = load("res://game/farm_layout.gd")
	var at: Vector2 = layout.hut_at()
	print("HUT ", at, " pc acquired ", scene.farm_pc.acquired, " mode ", scene.farm_pc.mode)
	scene._toggle_test_mode()
	scene.player.position = Vector3(at.x + 0.6, 0.4, at.y - 0.4)
	scene.player.velocity = Vector3.ZERO
	scene.cam_yaw = -0.75
	scene.cam_dist = 7.0
	for i in 40:
		await process_frame
	print("PLAYER ", scene.player.position, " CAM ", scene.cam.position)
	var img := root.get_texture().get_image()
	var path := OS.get_environment("SHOT_PATH")
	if path.is_empty():
		path = "/tmp/house_interior.png"
	img.save_png(path)
	print("SHOT ", path)
	quit(0)

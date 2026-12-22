extends SceneTree
## Round one hundred thirty-one eyes: mailbox at the
## driveway/road edge, dirt under the stone path, and
## the shop path with the unlock toggle forced on so
## Micheal can confirm the look before it flips live.
## xvfb-run godot --resolution 2400x1080 \
##   -s tests/round131_shop_path_shot.gd
func _shot(farm: Node, stand: Vector2, yaw: float,
		dist: float, path: String) -> void:
	farm.player.position = Vector3(stand.x, 0.2, stand.y)
	farm.player.velocity = Vector3.ZERO
	farm.cam_yaw = yaw
	farm.cam_dist = dist
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("SHOT ", path)
func _init() -> void:
	root.size = Vector2i(2400, 1080)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	farm.phase = "day"
	farm.weather = "clear"
	for i in 20:
		await process_frame
	farm.set_shop_unlocked(true)
	for i in 10:
		await process_frame
	# Mailbox corner: stand southeast, look northwest
	# up the driveway to the road edge.
	await _shot(farm, Vector2(9, 13),
		atan2(-6.7, -7.7), 11.0,
		"res://docs/shots/round131_mailbox_corner.png")
	# Shop path: stand on the center line, look east
	# down the stones to the shop door.
	await _shot(farm, Vector2(1, 9.1),
		atan2(1.0, 0.0), 11.0,
		"res://docs/shots/round131_shop_path.png")
	# Stone over dirt: spawn view up the tiki path.
	await _shot(farm, Vector2(0, 10), 0.0, 8.0,
		"res://docs/shots/round131_stone_dirt.png")
	quit(0)

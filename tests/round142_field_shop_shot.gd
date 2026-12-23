extends SceneTree
## Round one hundred forty-two eyes: shop
## dirt path (no stones) and the second
## fenced area triggered in, dirt path to
## its gate and on to the other field.
## Second field tucked close, not too close.
## xvfb-run godot --resolution 2400x1080 \
##   -s tests/round142_field_shop_shot.gd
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
	for i in 14:
		await process_frame
	farm.set_shop_unlocked(true)
	farm.set_gift_field_unlocked(true)
	for i in 10:
		await process_frame
	# Second field tucked close, not too close:
	# stand southwest of it, both fields and
	# the dirt path between their gates in frame.
	await _shot(farm, Vector2(6.5, -0.5),
		atan2(5.5, 7.5), 14.0,
		"res://docs/shots/round142_second_field.png")
	# Shop dirt path: center line, look east
	# down the dirt to the shop door, no stones.
	await _shot(farm, Vector2(1, 9.1),
		atan2(1.0, 0.0), 11.0,
		"res://docs/shots/round142_shop_dirt.png")
	farm.set_gift_field_unlocked(false)
	quit(0)

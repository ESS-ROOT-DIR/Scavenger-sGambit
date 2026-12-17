extends SceneTree
func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 60: await process_frame
	print("BUSHES ", farm.berry_nodes.size())
	farm.player.position = farm.berry_nodes[0].position + Vector3(0, 1, 3)
	for i in 30: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/shots/berry_bushes.png")
	quit(0)

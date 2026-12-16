extends SceneTree
func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 40:
		await process_frame
	farm.player.position = Vector3(18.0, 2.0, 18.0)
	for i in 60:
		await physics_frame
	farm._on_button("Action")
	for i in 18:
		await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/jump_shot.png")
	print("JUMP SHOT y=", farm.player.position.y, " vy=", farm.player.velocity.y)
	quit(0)

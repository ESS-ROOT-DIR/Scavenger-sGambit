extends SceneTree
func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	for i in 60:
		await process_frame
	main._started = true
	main._meta.gems = 7
	if main._player:
		main._spawn_gem_drop(main._player.global_position + Vector3(2.5, 0, -2.5))
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/shots/gem_hud_pickup.png")
	print("SHOT gem_box visible=", main._gem_box.visible,
		" pos=", main._gem_box.position, " minimap=", main._minimap.position)
	quit(0)

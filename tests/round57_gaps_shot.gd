extends SceneTree
## Round fifty-seven eyes: cast bar no text sexy
## zones border; in fence only in-hand seed chip.
## xvfb-run godot --resolution 1280x720 -s tests/round57_gaps_shot.gd
func _init() -> void:
	root.size = Vector2i(1280, 720)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 20:
		await process_frame
	farm.player.position = Vector3(21, 1, -8)
	farm.hand_seed = "herb"
	farm._refresh_hud()
	farm.set_process(false)
	# Zone widths as sweeping sets them (twig rod).
	farm.cast_good_zone.size = Vector2(171, 36)
	farm.cast_good_zone.position = Vector2(214.5, 14)
	farm.cast_great_zone.size = Vector2(57, 36)
	farm.cast_great_zone.position = Vector2(271.5, 14)
	farm.cast_marker.position.x = 360.0
	farm.cast_bar.visible = true
	farm.hud_seed_row.visible = true
	for i in 8:
		await process_frame
	farm.cast_bar.visible = true
	farm.hud_seed_row.visible = true
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round57_cast_bar.png")
	print("SHOT round57_cast_bar")
	quit()

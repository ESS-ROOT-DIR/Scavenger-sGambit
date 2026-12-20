extends SceneTree
## Round fifty-four eyes: credits overlay, dedication
## with no names, over the title border.
## xvfb-run godot --resolution 2400x1080 \
##   -s tests/round54_gaps_shot.gd
func _init() -> void:
	root.size = Vector2i(2400, 1080)
	var title = load("res://game/title.tscn").instantiate()
	root.add_child(title)
	for i in 20:
		await process_frame
	var btn: Button = title.find_child(
		"CreditsButton", true, false)
	btn.pressed.emit()
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	var out := "res://docs/shots/round54_credits.png"
	root.get_texture().get_image().save_png(out)
	print("SHOT ", out)
	quit()

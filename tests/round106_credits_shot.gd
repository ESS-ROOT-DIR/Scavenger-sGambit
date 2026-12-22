extends SceneTree
## Round one hundred six eyes: professional credits,
## dedication first, Micheal and Rook named.
## xvfb-run godot --resolution 2400x1080 \
##   -s tests/round106_credits_shot.gd
func _init() -> void:
	root.size = Vector2i(2400, 1080)
	var title = load("res://game/title.tscn") \
		.instantiate()
	root.add_child(title)
	for i in 20:
		await process_frame
	var button: Button = title.find_child(
		"CreditsButton", true, false)
	button.pressed.emit()
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	var out := "res://docs/shots/round106_credits.png"
	root.get_texture().get_image().save_png(out)
	print("SHOT ", out)
	quit()

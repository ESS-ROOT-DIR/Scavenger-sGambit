extends SceneTree
## Round one hundred sixty-two eyes: title screen
## before/after the title_border re-sync. The border
## is pinned; any pixel drift is a flag, not a ship.
## xvfb-run godot --resolution 2400x1080 \
##   -s tests/round162_title_shot.gd
func _init() -> void:
	root.size = Vector2i(2400, 1080)
	var title = load("res://game/title.tscn") \
		.instantiate()
	root.add_child(title)
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	var out := "res://docs/shots/round162_title.png"
	root.get_texture().get_image().save_png(out)
	print("SHOT ", out)
	quit()

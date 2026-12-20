extends SceneTree
## Round twenty eyes: hub Classes panel with fat
## always-shown scrollbar and reserved gutter, cards
## clear of the bar, phone aspect.
## xvfb-run godot --resolution 1280x720 -s tests/round20_gaps_shot.gd
func _init() -> void:
	root.size = Vector2i(1280, 720)
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	hub._toggle_classes()
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round20_gaps.png")
	print("SHOT round20 classes visible=",
		hub._classes_panel.visible)
	quit(0)

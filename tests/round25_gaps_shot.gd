extends SceneTree
## Round twenty-five eyes: hub one panel at a time.
## Quests opened, then Classes: only Classes stands,
## Quests closed behind it no longer. Phone aspect.
## xvfb-run godot --resolution 1280x720 -s tests/round25_gaps_shot.gd
func _init() -> void:
	root.size = Vector2i(1280, 720)
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	await process_frame
	hub._toggle_quests()
	await process_frame
	hub._toggle_classes()
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round25_gaps.png")
	print("SHOT round25 classes=", hub._classes_panel.visible,
		" quests=", hub._quests_panel.visible)
	quit(0)

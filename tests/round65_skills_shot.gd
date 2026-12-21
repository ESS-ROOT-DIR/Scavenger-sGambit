extends SceneTree
## Skills panel clamp eyes (Micheal 07:52): long
## relic line must wrap inside panel, never off right.
func _init() -> void:
	root.size = Vector2i(1600, 720)
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	for i in 420:
		await process_frame
	main._level = 10
	main._run_relics = ["a", "b", "c", "d", "e"]
	main._toggle_skill_panel()
	if main._loading_overlay: main._loading_overlay.visible = false
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round65_skills.png")
	print("SHOT round65_skills panel=", main._panel.get_global_rect())
	quit()

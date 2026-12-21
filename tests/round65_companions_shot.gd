extends SceneTree
## Companion cards eyes (Micheal 07:47): trio cards
## on archetype page when unlock owned.
func _init() -> void:
	root.size = Vector2i(1600, 720)
	var matches = load("res://game/matches.tscn").instantiate()
	root.add_child(matches)
	for i in 20:
		await process_frame
	if "companion" not in matches._meta.unlocks: matches._meta.unlocks.append("companion")
	matches._meta.companion_choice = "pet"
	matches._show_classes(false)
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round65_companions.png")
	print("SHOT round65_companions")
	quit()

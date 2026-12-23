extends SceneTree
## Round one hundred forty eyes: hub Quests
## and Rivals buttons with painted padlock
## medallions pre prestige, gate panel open.
## xvfb-run godot --resolution 2400x1080 -s
## tests/round140_lock_shot.gd
func _init() -> void:
	root.size = Vector2i(2400, 1080)
	var hub: Node = load(
		"res://game/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	await process_frame
	hub._meta.nightmare_nemesis_wins = 0
	hub._refresh_hub_buttons()
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round140_hub_locks.png")
	print("SHOT round140_hub_locks")
	hub._toggle_quests()
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round140_quests_gate.png")
	print("SHOT round140_quests_gate")
	quit(0)

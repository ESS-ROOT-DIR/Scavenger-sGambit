extends SceneTree
## Mini quests panel eyes-on: hub Quests panel with one
## claim ready, progress rows, final gift locked.
## xvfb-run godot --resolution 1280x720 -s tests/mini_quests_shot.gd
func _init() -> void:
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	for i in 12:
		await process_frame
	hub._meta.collected = {"wood": 250, "stone": 137,
		"herb": 400, "iron_ore": 44, "ironwood": 12,
		"mithril": 3, "heartwood": 0, "gold_ore": 6}
	hub._meta.mini_quests_claimed = ["herb"]
	hub._meta.final_gift_claimed = false
	hub._toggle_quests()
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/mini_quests_panel.png")
	print("MINI QUESTS SHOT saved")
	quit(0)

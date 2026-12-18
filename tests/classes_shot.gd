extends SceneTree
## Classes page + home buttons eyes-on, seeded lifetime stats.
## xvfb-run godot --resolution 1280x720 -s tests/classes_shot.gd
func _init() -> void:
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	for i in 12:
		await process_frame
	hub._meta.class_stats = {
		"shield": {"damage": 12480, "healing": 0, "kills": 96, "deaths": 7},
		"healer": {"damage": 3210, "healing": 9870, "kills": 41, "deaths": 5},
		"monk": {"damage": 15230, "healing": 640, "kills": 133, "deaths": 9},
		"starfall": {"damage": 8840, "healing": 1120, "kills": 77, "deaths": 12}}
	hub._meta.unlocks = ["class_healer", "class_monk", "starfall"]
	hub._meta.kept_relics_by_class = {
		"shield": {"id": "feather_step", "level": 3},
		"monk": {"id": "orbiting_blade_storm", "level": 2}}
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/hub_home_buttons.png")
	hub._toggle_classes()
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/classes_page.png")
	print("CLASSES SHOT ", img.get_size())
	quit(0)

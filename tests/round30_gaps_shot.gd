extends SceneTree
## Round thirty eyes: sexy difficulty buttons with
## gold padlocks top right, gate text after locked
## tap, Seed/Paste/Back fitted bottom right corner
## on class screen. Phone aspect 1280x720.
## xvfb-run godot --resolution 1280x720 -s tests/round30_gaps_shot.gd
func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(path)
	print("SHOT ", path, " ", img.get_size())

func _init() -> void:
	root.size = Vector2i(1280, 720)
	var matches = load("res://game/matches.tscn").instantiate()
	root.add_child(matches)
	for i in 15:
		await process_frame
	matches._meta.victories_by_difficulty = {}
	matches._meta.difficulty = 0
	matches._show_menu()
	for i in 10:
		await process_frame
	var hard = matches.find_child("DifficultyHard", true, false)
	if hard != null:
		hard.pressed.emit()
	for i in 10:
		await process_frame
	await _shot("res://docs/shots/round30_play.png")
	matches._show_classes(false)
	for i in 15:
		await process_frame
	await _shot("res://docs/shots/round30_classes_corner.png")
	matches.queue_free()
	await process_frame
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	for i in 15:
		await process_frame
	hub._toggle_classes()
	for i in 15:
		await process_frame
	await _shot("res://docs/shots/round30_classes_panel.png")
	quit(0)

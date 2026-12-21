extends SceneTree
## Round sixty-seven eyes: reel/drag icons unswitched.
## Fish on, released shows REEL (hold to reel in),
## held shows DRAG (ease off, let drag work).
## xvfb-run godot --resolution 1600x720 -s tests/round67_gaps_shot.gd
func _init() -> void:
	root.size = Vector2i(1600, 720)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 15:
		await process_frame
	var pier: Dictionary = farm.layout["pier"]
	var dock_end: Vector2 = pier["landing"] \
		+ pier["dir"] * float(pier["length"]) * 0.8
	farm.player.position = Vector3(dock_end.x, 1.0, dock_end.y)
	farm.pond.session.fish_id = "carp"
	farm.pond.session._start_reel()
	farm.touch.interact_held = false
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round67_released_reel.png")
	print("SHOT round67 released label=",
		farm.touch.action_label)
	farm.touch.interact_held = true
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round67_held_drag.png")
	print("SHOT round67 held label=",
		farm.touch.action_label)
	# Crafting menu click off anywhere close.
	farm.pond.session.state = "idle"
	farm._show_bag("grill", true)
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round67_grill_menu.png")
	var overlay: Control = farm.find_child(
		"CraftPanelOverlay", true, false)
	print("SHOT round67 grill overlay=", overlay != null,
		" panel=", farm.bag_panel.visible)
	if overlay:
		var click := InputEventMouseButton.new()
		click.pressed = true
		click.button_index = MOUSE_BUTTON_LEFT
		overlay.gui_input.emit(click)
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round67_grill_clickoff.png")
	print("SHOT round67 after click off panel=",
		farm.bag_panel.visible, " overlay=",
		farm.find_child("CraftPanelOverlay",
			true, false) != null)
	quit(0)

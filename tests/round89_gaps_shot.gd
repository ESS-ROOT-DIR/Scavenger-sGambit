extends SceneTree
## Round eighty-nine eyes: Vulcan button cluster,
## dash rocket boots beside jump big bomb.
## xvfb-run godot --resolution 1600x900 -s tests/round89_gaps_shot.gd
func _init() -> void:
	await process_frame
	root.size = Vector2i(1600, 900)
	var bg := ColorRect.new()
	bg.color = Color(0.10, 0.12, 0.18)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var touch: Control = load(
		"res://game/touch_controls.gd").new()
	root.add_child(touch)
	touch.skill_class = "bomber"
	touch.dash_class_unlocked = true
	touch.jump_class_unlocked = true
	touch.cooldowns = {"dash": 1.0, "jump": 1.0,
		"attack": 1.0, "craft": 0.0, "skill": 0.0}
	for i in 20:
		await process_frame
	touch.queue_redraw()
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round89_vulcan_buttons.png")
	print("SHOT docs/shots/round89_vulcan_buttons.png")
	quit(0)

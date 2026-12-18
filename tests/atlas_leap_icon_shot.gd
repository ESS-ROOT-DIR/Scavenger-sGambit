extends SceneTree
## Atlas level 5: jump button shows heroic leap art.
## xvfb-run godot --resolution 1280x720 -s tests/atlas_leap_icon_shot.gd
func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
	main._collect_xp(65 + 130 + 195 + 260)
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/atlas_leap_icon.png")
	# Crop thumb cluster bottom-right for a readable montage.
	var crop := img.get_region(Rect2i(760, 360, 520, 360))
	crop.save_png("res://docs/shots/atlas_leap_icon_crop.png")
	print("ATLAS LEAP SHOT level ", main._level, " jump_unlocked ", main._touch.jump_class_unlocked)
	quit(0)

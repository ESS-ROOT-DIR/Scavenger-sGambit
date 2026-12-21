extends SceneTree
## Round sixty-nine eyes: Vex in Act 2, feet planted.
## xvfb-run godot --resolution 1600x720 -s tests/round69_gaps_shot.gd
func _init() -> void:
	root.size = Vector2i(1600, 720)
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.drafted_relics = []
	main._meta.kept_relic = {}
	main._meta.class_relics = {}
	main._reset_run(false)
	main._transition_stage = -1
	main._transition_left = 0.0
	main.build_act(1)
	main._started = true
	main._revealed = true
	main._panel.visible = false
	main._panel_id = ""
	paused = false
	for i in 30:
		await physics_frame
	var vex: Node3D = null
	for r in main._rivals:
		if str(r.get_meta("archetype", "")) == "climber":
			vex = r
	if vex:
		vex.brain.enabled = false
		var fwd := Vector3(-sin(main._cam_yaw), 0,
			-cos(main._cam_yaw))
		vex.global_position = main._player.global_position \
			+ fwd.normalized() * 5.0 + Vector3(0, 0.5, 0)
		vex.facing = -fwd.normalized()
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round69_vex_act2.png")
	print("SHOT round69 vex=", vex.global_position if vex else "none")
	quit()

extends SceneTree
## Round thirteen eyes-on: player standing ON a plot
## bed (step-up, feet on soil not buried), rival
## class flavor poses, Merlin beam stack pips lit
## over the center rival. Phone aspect.
## xvfb-run godot --resolution 1280x720 -s tests/round13_gaps_shot.gd
const PlotStages := preload(
	"res://game/plot_stage_visuals.gd")
const BeamStackPips := preload(
	"res://addons/beam_stack_pips/beam_stack_pips.gd")
func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("mage")
	for i in 600:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	main._started = true
	main._revealed = true
	if main._loading_overlay:
		main._loading_overlay.visible = false
	if main._panel:
		main._panel.visible = false
	var center: Vector3 = main._terrain.ground_position(
		0.0, -6.0, 0.2)
	var bed_at := center + Vector3(-2.4, -0.2, 0.0)
	PlotStages.build(main, "half", bed_at, "herb")
	var pips: Node3D = BeamStackPips.new()
	main.add_child(pips)
	for i in 90:
		await process_frame
		var shown := 0
		for rival in main._rivals:
			if shown < 3:
				rival.global_position = center + Vector3(
					0.6 + float(shown) * 1.7, 0.2, 0.0)
				rival.visible = true
				shown += 1
			else:
				rival.global_position = Vector3(-40, 2, -40)
				rival.visible = false
		for creature in main._creatures:
			creature.global_position = Vector3(40, 2, -40)
			creature.visible = false
		# Feet on the soil top: bed_at.y + 0.33.
		main._player.global_position = bed_at \
			+ Vector3(0, 0.35, 0)
		main._player.velocity = Vector3.ZERO
		pips.show_stacks(center + Vector3(2.3, 2.4, 0), 5)
		main._cam_yaw = 0.0
		main._cam_pitch = 0.45
		main._cam_dist = 9.0
		main._started = true
		main._revealed = true
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/round13_gaps.png")
	print("ROUND13 SHOT ", img.get_size(),
		" player_y=", main._player.global_position.y,
		" bed_top=", bed_at.y + 0.33,
		" pips=", pips.lit_count(),
		" rival_classes=", main._rivals.map(
			func(r): return str(r.get("class_id"))))
	quit(0)

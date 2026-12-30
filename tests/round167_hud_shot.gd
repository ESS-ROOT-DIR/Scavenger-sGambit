extends SceneTree
## Round167 eyes: match HUD unit frame, wallet panels,
## buff chips and shield overlay before/after the
## hud_toolkit catalog sync, phone aspect.
##   xvfb-run godot --resolution 2400x1080 \
##     -s tests/round167_hud_shot.gd -- before
func _snap(suffix: String) -> void:
	for i in 15:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round167_hud_%s.png" % suffix)
	print("SHOT round167 hud ", suffix)

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var suffix := str(args[0]) if args.size() > 0 \
		else "after"
	root.size = Vector2i(2400, 1080)
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 0
	main._start_run("shield")
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	main._started = true
	main._revealed = true
	main._run_over = false
	if main._panel:
		main._panel.visible = false
	main._level = 7
	main._recompute_stats(true)
	var hp: Node = main._player_health
	hp.health = main._max_health * 0.9
	main._health = hp.health
	hp.reset_bubbles_act_clean()
	main.set_meta("sprite_next", 0.0)
	main._tick_sprite_mend("sprite")
	main.set_meta("sprite_next", 0.0)
	main._tick_sprite_mend("sprite")
	main._update_phase(true, 0.0)
	var overlay: Panel = main.get_meta(
		"shield_overlay", null)
	print("ROUND167 hud overlay=", overlay.position,
		" size=", overlay.size,
		" wallet=", main._gem_box.position,
		" ", main._gem_box.size)
	await _snap(suffix)
	quit(0)

extends SceneTree
## Round 153 eyes: Atlas with Pip, three spectral
## swords, rival Pip owning the sibling name, and
## shield overlay plus +N on the HP bar.
## xvfb-run godot --resolution 1280x720 \
##   -s tests/round153_pip_swords_shield_shot.gd

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	if not main._meta.unlocks.has("companion"):
		main._meta.unlocks.append("companion")
	main._meta.companion_choice = "pet"
	main._reset_run(false)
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
	main._level = 5
	main._recompute_stats(true)
	main._run_relics.clear()
	main._run_relic_affixes.clear()
	main._sync_relic_tree()
	for relic in main._relics:
		if relic.id == "orbiting_blades":
			main._grant_relic(relic)
	for orb in main._orbitals.duplicate():
		main._free_now(orb)
	main._orbitals.clear()
	var rival_pip: Node3D = \
		main._make_companion_familiar("pet")
	main.add_child(rival_pip)
	rival_pip.global_position = \
		main._player.global_position + Vector3(7, 0.3, 0)
	for i in 12:
		main._tick_player_autos(0.016)
		await process_frame
	main._player_health.reset_bubbles_act_clean()
	main._player_health.health = main._max_health
	main._health = main._max_health
	main._player_health.grant_bubble(35.0, "static")
	main._update_phase(true, 0.0)
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var hud := img.get_region(Rect2i(35, 25, 340, 85))
	hud.resize(1020, 255, Image.INTERPOLATE_NEAREST)
	var body := img.get_region(Rect2i(390, 170, 500, 420))
	body.resize(1020, 857, Image.INTERPOLATE_NEAREST)
	var sheet := Image.create(1020, 1112, false,
		Image.FORMAT_RGBA8)
	sheet.fill(Color(0.03, 0.03, 0.05, 1.0))
	sheet.blit_rect(hud, Rect2i(0, 0, 1020, 255),
		Vector2i.ZERO)
	sheet.blit_rect(body, Rect2i(0, 0, 1020, 857),
		Vector2i(0, 255))
	sheet.save_png(
		"res://docs/shots/round153_pip_swords_shield.png")
	print("ROUND153 PIP SWORDS SHIELD SHOT orbitals=",
		main._orbitals.size(),
		" bubble=", main._player_health.bubble_total())
	quit(0)

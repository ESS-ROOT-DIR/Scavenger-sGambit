extends SceneTree
## Relic screen eyes-on: double synergy options, phone aspect.
## xvfb-run godot --resolution 1280x720 -s tests/relic_screen_shot.gd
func _init() -> void:
	root.size = Vector2i(1280, 720)
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 0
	main._meta.kept_relics_by_class = {"shield": {"id": "feather_step", "level": 3}}
	main._reset_run(false)
	main._start_run("shield")
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
	main._grant_relic(main._relics_by_id()["blood_pact"])
	main._show_relic_screen(func() -> void: pass)
	main._relic_reveal.tick(10.0)
	for i in main._relic_cards.size():
		main._relic_cards[i].modulate.a = 1.0
		main._relic_cards[i].scale = Vector2.ONE
	for i in 10:
		await process_frame
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/relic_screen.png")
	print("saved docs/shots/relic_screen.png")
	quit(0)

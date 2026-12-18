extends SceneTree
## Gold node eyes-on: Act 1 daylight, gold lined up with stone
## and iron on the flat shrine pad.
## xvfb-run godot --resolution 1280x720 -s tests/gold_node_shot.gd
func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	for i in 600:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	var gold: Node3D = null
	var iron: Node3D = null
	var stone: Node3D = null
	for node in main._nodes:
		if gold == null and node.kind == "gold":
			gold = node
		if iron == null and node.kind == "iron":
			iron = node
		if stone == null and node.kind == "rock":
			stone = node
	if gold == null and stone != null:
		gold = stone
		gold.kind = "gold"
		main._apply_gold_visual(gold, RandomNumberGenerator.new())
		stone = null
	var gc := 0
	for n in main._nodes:
		if n.kind == "gold":
			gc += 1
	print("COUNTS gold=", gc, " nodes=", main._nodes.size())
	var ground := func(x: float, z: float) -> Vector3:
		return main._terrain.ground_position(x, z, 0.0)
	if gold:
		gold.global_position = ground.call(0.0, 4.0)
	if stone:
		stone.global_position = ground.call(-3.0, 4.0)
	if iron:
		iron.global_position = ground.call(3.0, 4.0)
	for rival in main._rivals:
		rival.global_position = ground.call(-40.0, -40.0)
	for creature in main._creatures:
		creature.global_position = ground.call(40.0, -40.0)
	main._player.global_position = ground.call(0.0, 10.0)
	main._started = true
	main._revealed = true
	if main._loading_overlay:
		main._loading_overlay.visible = false
	if main._panel:
		main._panel.visible = false
	for i in 30:
		await process_frame
		main._cam_yaw = 0.0
		main._cam_dist = 10.0
		main._revealed = true
		main._started = true
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/gold_node.png")
	print("GOLD SHOT ", img.get_size())
	quit(0)

extends SceneTree
## Mithril node eyes-on: Act 2 scatter, camera on a real mithril
## node with heartwood/iron/stone neighbours pulled into frame.
## xvfb-run godot --resolution 1280x720 -s tests/mithril_node_shot.gd
func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
	main.build_act(1)
	var mithril: Node3D = null
	var heartwood: Node3D = null
	var iron: Node3D = null
	var stone: Node3D = null
	for node in main._nodes:
		if mithril == null and node.has_meta("mithril"): mithril = node
		if heartwood == null and node.has_meta("heartwood"): heartwood = node
		if iron == null and node.kind == "iron" and not node.has_meta("mithril"): iron = node
		if stone == null and node.kind == "rock" and not node.has_meta("mithril"): stone = node
	var mc := 0
	var hc := 0
	for n in main._nodes:
		if n.has_meta("mithril"): mc += 1
		if n.has_meta("heartwood"): hc += 1
	print("COUNTS mithril=", mc, " heartwood=", hc, " nodes=", main._nodes.size())
	print("MITHRIL ", mithril.global_position if mithril else "none",
		" heartwood ", heartwood != null, " iron ", iron != null, " stone ", stone != null)
	# Line the comparison nodes up beside the mithril node.
	var base: Vector3 = mithril.global_position
	var ground := func(x: float, z: float) -> Vector3:
		return main._terrain.ground_position(x, z, 0.0)
	if stone: stone.global_position = ground.call(base.x - 4.5, base.z)
	if iron: iron.global_position = ground.call(base.x - 2.2, base.z)
	if heartwood: heartwood.global_position = ground.call(base.x + 3.2, base.z)
	main._player.global_position = ground.call(base.x, base.z + 5.5)
	main._player.facing_yaw = 0.0
	main._cam_yaw = 0.0
	main._cam_dist = 11.0
	main._started = true
	main._revealed = true
	if main._loading_overlay: main._loading_overlay.visible = false
	if main._panel: main._panel.visible = false
	for i in 30:
		await process_frame
		main._cam_yaw = 0.0
		main._cam_dist = 11.0
		main._revealed = true
		main._started = true
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/mithril_node.png")
	print("MITHRIL SHOT ", img.get_size())
	quit(0)

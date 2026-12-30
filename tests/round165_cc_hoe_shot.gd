extends SceneTree
## Round one hundred sixty-five eyes: CC visuals
## before/after the catalog sync (stun stars, vine
## root coils, slow ring, rope-trap root coils,
## disengage slow ring) and the phone-verified hoe
## stroke frames (side impact/drag, game impact).
## xvfb-run godot --resolution 1600x900 -s \
##   tests/round165_cc_hoe_shot.gd
const GameClock := preload(
	"res://addons/game_clock/game_clock.gd")

func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := "res://docs/shots/round165_%s.png" % name
	img.save_png(path)
	print("ROUND165 SHOT saved ", path, " ",
		img.get_size())

func _cc(body: Node, part: String) -> bool:
	var node_root := body.get_node_or_null("CCVisuals")
	if node_root == null or not node_root.visible:
		return false
	var node := node_root.get_node_or_null(part)
	return node != null and node.visible

func _init() -> void:
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("archer")
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	var at: Vector3 = main._player.global_position
	var r0: Node3D = main._rivals[0]
	var r1: Node3D = main._rivals[1]
	var r2: Node3D = main._rivals[2]
	for r in main._rivals:
		if r != r0 and r != r1 and r != r2:
			r.global_position = at + Vector3(40, 0, 40)
	# Player vine-rooted, r0 stunned, r1 slowed,
	# r2 rope-trapped (trap slot only, no slow slot).
	for i in 20:
		main._player.set_meta("slow_left", 30.0)
		main._player.set_meta("slow_amount", 0.9)
		main._player.set_meta("slow_decay", true)
		r0.set_meta("stun_left", 30.0)
		r1.set_meta("slow_left", 30.0)
		r1.set_meta("slow_amount", 0.5)
		r1.set_meta("slow_decay", false)
		r2.set_meta("trap_slow_left", 30.0)
		r2.set_meta("trap_slow_amount", 0.9)
		r0.global_position = at + Vector3(-3.4, 0.2, -1.2)
		r1.global_position = at + Vector3(3.4, 0.2, -1.2)
		r2.global_position = at + Vector3(1.7, 0.2, -2.6)
		for r in [r0, r1, r2]:
			r.velocity = Vector3.ZERO
			if r.brain:
				r.brain.enabled = false
		GameClock._now = 1.0
		main._tick_creatures(0.016)
		await process_frame
	print("ROUND165 CC player coils=",
		_cc(main._player, "RootCoils"),
		" r0 stars=", _cc(r0, "StunStars"),
		" r1 ring=", _cc(r1, "SlowRing"),
		" r2 trap coils=", _cc(r2, "RootCoils"),
		" r2 ring=", _cc(r2, "SlowRing"))
	await _snap("cc")
	# Disengage slot only on r2: slow ring, no coils.
	for i in 5:
		r2.set_meta("trap_slow_left", 0.0)
		r2.set_meta("disengage_slow_left", 30.0)
		r2.set_meta("disengage_slow_amount", 0.5)
		r2.global_position = at + Vector3(1.7, 0.2, -2.6)
		r2.velocity = Vector3.ZERO
		GameClock._now = 1.0
		main._tick_creatures(0.016)
		await process_frame
	print("ROUND165 CC r2 disengage ring=",
		_cc(r2, "SlowRing"),
		" coils=", _cc(r2, "RootCoils"),
		" slow_left restored=",
		r2.get_meta("slow_left", -99.0))
	await _snap("cc_disengage")
	main.queue_free()
	await process_frame
	# Hoe stroke frames, farm beside the bed.
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	farm.phase = "day"
	farm.weather = "clear"
	for i in 8:
		await process_frame
	while farm.meta.farm_plots.size() < 1:
		farm.meta.farm_plots.append({"state": "empty"})
	farm.meta.farm_plots[0] = {"state": "empty"}
	farm._refresh_crops()
	if farm.ui != null:
		farm.ui.visible = false
	farm.player.position = farm.plot_pos[0] \
		+ Vector3(0, 0.02, 1.55)
	farm.player.velocity = Vector3.ZERO
	farm._start_tend(0)
	farm.set_process(false)
	farm.player.set_process(false)
	var limb = farm.player.get_node_or_null("LimbAnim")
	if limb:
		limb.set_process(false)
	for entry in [[0.30, "hoe_lift"], [0.46, "hoe_impact"],
			[0.68, "hoe_drag"]]:
		for i in 5:
			farm.player.position = farm.plot_pos[0] \
				+ Vector3(0, 0.02, 1.55)
			var t: float = 1.6 * float(entry[0])
			farm.tend_start_unix = \
				Time.get_unix_time_from_system() - t
			farm.tend_t = t
			farm.player.velocity = Vector3.ZERO
			farm._update_tend(0.016)
			farm.cam.position = farm.player.position \
				+ Vector3(3.4, 1.55, 0.35)
			farm.cam.look_at(farm.player.position
				+ Vector3(0, 0.75, -0.45))
			await process_frame
		await _snap(str(entry[1]))
	quit(0)

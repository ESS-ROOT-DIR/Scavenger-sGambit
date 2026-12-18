extends SceneTree
## Micheal: transition/countdown gone on phone; traversal
## leeway higher than grass, slope actually allows, slow.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func make_ramp(parent: Node, deg: float, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6, 0.5, 14)
	shape.shape = box
	body.add_child(shape)
	body.position = at
	body.rotation.x = deg_to_rad(deg)
	parent.add_child(body)
	return body

func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	# Transition armed and visible from launch.
	check("launch overlay visible", main._loading_overlay.visible)
	check("launch timer visible gold 5", main._loading_timer_label.visible
		and main._loading_timer_label.text == "5", main._loading_timer_label.text)
	var top: CanvasLayer = main.get_node_or_null("LoadingLayer")
	check("overlay own top layer", top != null and top.layer == 100
		and main._loading_overlay.get_parent() == top)
	check("transition armed stage>=0", main._transition_stage >= 0
		and main._transition_left > 4.0, [main._transition_stage, main._transition_left])
	# Reveal-sync cannot bypass an armed transition.
	main._process(0.016)
	check("no reveal bypass", not main._revealed and main._loading_overlay.visible)
	# Countdown ticks down visibly.
	for i in 40: main._tick_act_transition(0.04)
	check("countdown ticking", main._loading_timer_label.text in ["4", "3"]
		and main._loading_overlay.visible, main._loading_timer_label.text)
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
	check("reveal after countdown", main._revealed and not main._loading_overlay.visible)
	# Between acts: cover + timer return.
	main._begin_act_transition(1)
	check("act2 cover timer back", main._loading_overlay.visible
		and main._loading_timer_label.visible
		and main._loading_timer_label.text == "5")
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)

	# Traversal leeway: floor angles.
	check("atlas floor angle 65", rad_to_deg(main._player.floor_max_angle) >= 65.0,
		rad_to_deg(main._player.floor_max_angle))
	check("rival floor angle 65", rad_to_deg(main._rivals[0].floor_max_angle) >= 65.0,
		rad_to_deg(main._rivals[0].floor_max_angle))
	# Real climb: 60-degree ramp, walk up it, gain height slow.
	var arena := Node3D.new()
	root.add_child(arena)
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var fshape := CollisionShape3D.new()
	var fbox := BoxShape3D.new()
	fbox.size = Vector3(30, 0.5, 30)
	fshape.shape = fbox
	floor_body.add_child(fshape)
	floor_body.position = Vector3(40, 29.75, 40)
	arena.add_child(floor_body)
	# Ramp rising toward -z: rotate x negative tilts far edge up.
	make_ramp(arena, 60.0, Vector3(40, 36.0, 36.0))
	var player: CharacterBody3D = main._player
	player.global_position = Vector3(40, 30.3, 42)
	player.velocity = Vector3.ZERO
	player.move_yaw = 0.0
	main.set_process(false) # motor test: main would zero input
	player.move_input = Vector2(0, 1)
	var start_y := player.global_position.y
	var start_z := player.global_position.z
	for i in 600:
		await physics_frame
	player.move_input = Vector2.ZERO
	check("60deg ramp climbed", player.global_position.y > start_y + 1.0,
		[player.global_position, start_y])
	check("60deg climb slow not launch", player.global_position.z > start_z - 12.0,
		player.global_position.z - start_z)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

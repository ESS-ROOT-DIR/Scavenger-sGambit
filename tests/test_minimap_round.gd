extends SceneTree
## Minimap: round, borderless, player center, turns with camera.
var _pass := 0
var _fail := 0
func check(name: String, ok: bool) -> void:
	if ok: _pass += 1
	else: _fail += 1; print("FAIL ", name)

func _init() -> void:
	var mm = load("res://game/minimap.gd")
	# Camera yaw 0 looks -z: north is up, east is right.
	var n: Vector2 = mm.world_to_map(Vector2(0, -10), 0.0, 2.5)
	check("north up", n.is_equal_approx(Vector2(0, -25)))
	var e: Vector2 = mm.world_to_map(Vector2(10, 0), 0.0, 2.5)
	check("east right", e.is_equal_approx(Vector2(25, 0)))
	# Camera turned to look +x (yaw -PI/2): east now up, north left.
	var e2: Vector2 = mm.world_to_map(Vector2(10, 0), -PI / 2.0, 2.5)
	check("turned east up", e2.distance_to(Vector2(0, -25)) < 0.01)
	var n2: Vector2 = mm.world_to_map(Vector2(0, -10), -PI / 2.0, 2.5)
	check("turned north left", n2.distance_to(Vector2(-25, 0)) < 0.01)
	# Player relative to self is center at any yaw.
	for yaw in [0.0, 1.3, -2.7, PI]:
		check("player center yaw %s" % yaw,
			mm.world_to_map(Vector2.ZERO, yaw, 2.5) == Vector2.ZERO)
	# Live: minimap node exists, square bounds drawn round, no border
	# stroke in source, redraws fast enough to turn smoothly.
	var src := FileAccess.get_file_as_string("res://game/minimap.gd")
	check("third of map across", mm.VIEW_RADIUS * 2.0 == 120.0 / 3.0)
	check("no rect border", not src.contains("draw_rect"))
	check("no arc border", not src.contains("draw_arc"))
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	for i in 600:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
	check("minimap live", main._minimap != null)
	check("minimap square bounds", main._minimap.size.x == main._minimap.size.y)
	print("MINIMAP ", _pass, " PASS / ", _fail, " FAIL")
	quit(1 if _fail > 0 else 0)

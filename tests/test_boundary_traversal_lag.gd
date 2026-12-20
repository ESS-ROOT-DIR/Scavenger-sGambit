extends SceneTree
## Micheal video: Acts 2-4 invisible barrier far off edge;
## Atlas stomp only on heroic leap landing; heightmap
## graceful traversal extreme reduced speed, no hopping;
## Act 3 start lag: cleanup/rebuild verified, pools survive.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
func count_nodes(n: Node) -> int:
	var c := 1
	for ch in n.get_children(): c += count_nodes(ch)
	return c
func _init() -> void:
	var Trav := load("res://game/terrain_traversal.gd")
	check("flat full speed", Trav.slope_speed_mult(0.0) == 1.0)
	check("walkable slope reduced", Trav.slope_speed_mult(0.45) > 0.6 and Trav.slope_speed_mult(0.45) < 0.7, Trav.slope_speed_mult(0.45))
	check("climbable extreme reduced", Trav.slope_speed_mult(0.90) > 0.28 and Trav.slope_speed_mult(0.90) < 0.36, Trav.slope_speed_mult(0.90))
	check("extreme slope crawls not blocks", Trav.slope_speed_mult(1.4) > 0.10 and Trav.slope_speed_mult(1.4) < 0.20, Trav.slope_speed_mult(1.4))
	var n := Vector3(-0.6, 0.8, 0).normalized()
	check("uphill grade positive", Trav.uphill_grade(n, Vector3(1, 0, 0)) > 0.5, Trav.uphill_grade(n, Vector3(1, 0, 0)))
	check("downhill no slow", Trav.uphill_grade(n, Vector3(-1, 0, 0)) == 0.0)
	var main_text := FileAccess.get_file_as_string("res://game/main.gd")
	check("boundary at visible rim", main_text.contains("const MAP_BOUND := 58.5") and not main_text.contains("-52.0, 52.0"))
	check("dash bash not stomp timer", not main_text.contains("timeout.connect(_shield_slam)") and main_text.contains("_shield_bash()"))
	check("landing slam leap only", main_text.contains("if _class_id == \"shield\" and _leap_was_active:"))
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	check("player floor angle traverses", rad_to_deg(main._player.floor_max_angle) >= 50.0, rad_to_deg(main._player.floor_max_angle))
	check("rival floor angle traverses", rad_to_deg(main._rivals[0].floor_max_angle) >= 50.0, rad_to_deg(main._rivals[0].floor_max_angle))
	# Boundary: place beyond old 52, inside rim: stays.
	main._player.global_position = Vector3(56.0, main._player.global_position.y, 0)
	main._process(0.016)
	check("56m inside boundary kept", main._player.global_position.x > 55.0, main._player.global_position.x)
	main._player.global_position = Vector3(70.0, main._player.global_position.y, 0)
	main._process(0.016)
	check("beyond rim clamped 58.5", is_equal_approx(main._player.global_position.x, 58.5), main._player.global_position.x)
	# Cleanup/rebuild same act twice: node count stable
	# (no leak), pools valid. Act content size differs
	# by design (Act 3 deer/rats, boar Act 4), leak is same-act.
	for j in 10:
		main._burst(main._player.global_position, Color.RED, 10, 3.0)
	var counts: Array = []
	for act_i in [2, 2]:
		var t0 := Time.get_ticks_msec()
		main._begin_act_transition(act_i)
		check("act%d cleanup world empty" % (act_i + 1), main._world.get_child_count() == 0)
		finish_transition(main)
		counts.append(count_nodes(main))
		print("ACT", act_i + 1, " rebuild ms ", Time.get_ticks_msec() - t0, " nodes ", counts[-1])
		var pool_valid := main._vfx_pool == null \
			or is_instance_valid(main._vfx_pool)
		var live_burst: int = main._ensure_vfx_pool().stats()["live_burst"]
		check("act%d burst pool survives cleanup" % (act_i + 1), pool_valid and live_burst <= 12, live_burst)
	check("node count stable acts", abs(counts[0] - counts[1]) < 600, counts)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

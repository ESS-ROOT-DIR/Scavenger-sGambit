extends SceneTree
## Micheal: Atlas heroic leap 50% further without breaking
## feel (same height/airtime), landing stun 1 sec base
## +1 slam_stun at level 5 (leap unlock level) = 2 sec.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	main._collect_xp(65 + 130 + 195 + 260)
	check("atlas level5 leap unlocked", main._level == 5)
	for i in 120:
		if main._player.is_on_floor(): break
		await physics_frame
	# Feel unchanged: height 4m, rise 0.50s, fall 0.39s.
	var p: Node = main._player
	var height: float = p.LEAP_SPEED * p.LEAP_SPEED / (2.0 * p.LEAP_GRAVITY_RISE)
	var rise_t: float = p.LEAP_SPEED / p.LEAP_GRAVITY_RISE
	var fall_t: float = sqrt(2.0 * height / p.LEAP_GRAVITY_FALL)
	check("leap feel height airtime unchanged", is_equal_approx(height, 4.0) and is_equal_approx(rise_t, 0.5) and fall_t < rise_t, [height, rise_t, fall_t])
	var run_speed: float = p.SPEED * p.speed_mult
	var old_distance: float = run_speed * (rise_t + fall_t)
	# Enemies: one will be at landing, one far away.
	var near_foe: Node3D = main._rivals[0]
	var far_foe: Node3D = main._rivals[1]
	# Landing slam spares a friendly rival by law; Iris
	# disposition rolls with world seed, so pin enemy.
	main._rival_entry(near_foe.rival_name)["disposition"] = "enemy"
	for foe in [near_foe, far_foe]:
		foe.alive = true
		foe.health_node.health = 1000.0
		foe.health = 1000.0
		foe.set_meta("stun_left", 0.0)
		if foe.brain: foe.brain.enabled = false
	far_foe.global_position = p.global_position + Vector3(30, 0, 30)
	p.move_input = Vector2(0, 1)
	p.move_yaw = 0.0
	p.facing_yaw = 0.0
	var start: Vector3 = p.global_position
	main.set_meta("leap_cd", 0.0)
	main._on_jump()
	check("leap horizontal speed 1.5x run", is_equal_approx(Vector2(p.velocity.x, p.velocity.z).length(), run_speed * 1.5), [p.velocity, run_speed])
	p.move_input = Vector2.ZERO
	var placed := false
	var max_stun := 0.0
	var brain_off_when_stunned := false
	for i in 300:
		await physics_frame
		if not placed and p.velocity.y < 0.0:
			near_foe.global_position = p.global_position + Vector3(2, -2, 0)
			placed = true
		max_stun = maxf(max_stun, float(near_foe.get_meta("stun_left", 0.0)))
		if max_stun > 0.0 and (near_foe.brain == null or not near_foe.brain.enabled):
			brain_off_when_stunned = true
		if placed and p.is_on_floor() and not p.leap_active and max_stun > 0.0:
			break
	# Main landing tick runs in _process; give it frames.
	for i in 10:
		await process_frame
		max_stun = maxf(max_stun, float(near_foe.get_meta("stun_left", 0.0)))
		if max_stun > 0.0 and (near_foe.brain == null or not near_foe.brain.enabled):
			brain_off_when_stunned = true
		if max_stun > 0.0: break
	var travelled: float = Vector2(p.global_position.x - start.x, p.global_position.z - start.z).length()
	check("leap distance about 50 percent further", travelled > old_distance * 1.35, [travelled, old_distance])
	var stun: float = max_stun
	check("landing enemy stunned 2 sec at level5", stun > 1.5 and stun <= 2.0, stun)
	check("landing stun brain disabled", brain_off_when_stunned)
	check("far enemy not stunned positive control", float(far_foe.get_meta("stun_left", 0.0)) == 0.0, far_foe.get_meta("stun_left", 0.0))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

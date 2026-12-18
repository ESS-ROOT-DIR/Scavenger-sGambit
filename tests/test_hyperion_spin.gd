extends SceneTree
## Hyperion Lv5 optional jump spin: double press, 30s CD,
## AOE flash 10m heal20 bubble20 no regen no cap, stun 5s.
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
	main._meta.difficulty = 0
	main._meta.kept_relics_by_class = {}
	main._reset_run(false)
	main._start_run("starfall")
	finish_transition(main)
	main._level = 5
	main._recompute_stats(false)
	main._player_health.health = 30.0
	main._health = 30.0
	main._player_health.shield = 0.0
	main._player_health.shield_max = 0.0
	var foe: Node3D = main._rivals[0]
	foe.global_position = main._player.global_position + Vector3(9, 0, 0)
	foe.set_meta("stun_left", 0.0)
	# Friend inside heals, neutral inside unharmed unhealed.
	var friend: Node3D = main._rivals[2]
	friend.global_position = main._player.global_position + Vector3(5, 0, 0)
	friend.health_node.max_health = 100.0
	friend.health_node.health = 40.0
	friend.health_node.shield = 0.0
	friend.set_meta("stun_left", 0.0)
	main._meta.rival_state[friend.rival_name]["disposition"] = "friend"
	main._meta.rival_state[foe.rival_name]["disposition"] = "enemy"
	var neutral: Node3D = main._rivals[1]
	neutral.global_position = main._player.global_position + Vector3(6, 0, 0)
	neutral.health_node.max_health = 100.0
	neutral.health_node.health = 40.0
	neutral.health_node.shield = 0.0
	neutral.set_meta("stun_left", 0.0)
	main._meta.rival_state[neutral.rival_name]["disposition"] = "neutral"
	var far: Node3D = main._rivals[1]
	# far control is the neutral moved out after flash checks

	# First press: plain jump, no flash (optional).
	main._on_jump()
	check("first press plain jump no flash",
		main._player_health.health == 30.0
		and main._player_health.shield == 0.0
		and float(foe.get_meta("stun_left")) == 0.0)
	# Second press inside window: spin flash.
	main._on_jump()
	check("spin heal20 bubble20",
		main._player_health.health == 50.0
		and main._player_health.shield == 20.0,
		[main._player_health.health, main._player_health.shield])
	check("stun 10m 5s enemy only",
		float(foe.get_meta("stun_left")) == 5.0)
	check("flash heals friend bubble20 no harm",
		friend.health_node.health == 60.0
		and friend.health_node.shield == 20.0
		and float(friend.get_meta("stun_left")) == 0.0,
		[friend.health_node.health, friend.health_node.shield])
	check("flash neutral unharmed unhealed",
		neutral.health_node.health == 40.0
		and neutral.health_node.shield == 0.0
		and float(neutral.get_meta("stun_left")) == 0.0)
	check("30s cooldown set",
		float(main.get_meta("hyperion_spin_cd")) >
			Time.get_ticks_msec() / 1000.0 + 29.0)
	# No cap, no regen: bubble stacks past max, never refills.
	main._player_health.add_bubble_no_regen(20.0)
	check("bubble no cap stacks", main._player_health.shield == 40.0
		and main._player_health.shield_max == 0.0)
	main._player_health.shield = 25.0
	for i in 120:
		main._player_health._physics_process(1.0)
	check("bubble no regen", main._player_health.shield == 25.0,
		main._player_health.shield)
	# Cooldown blocks re-spin: double press does nothing.
	main._player_health.health = 30.0
	main._on_jump()
	main._on_jump()
	check("cooldown blocks spin", main._player_health.health == 30.0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

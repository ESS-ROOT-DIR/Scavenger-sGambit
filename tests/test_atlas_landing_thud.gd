extends SceneTree
## Atlas landing thud (Micheal 2026-12-18): plain landing
## tiny damage scaled between weapon damage and drop height,
## capped at bat roost height, one slow stack to enemies in
## hefty radius. Leap landing slam stays distinct. Held
## weapon visual attaches on the creator vessel body.
## Run: godot --headless -s tests/test_atlas_landing_thud.gd
var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name \
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)

func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	for i in 240:
		if main._player.is_on_floor():
			break
		await physics_frame
	main._fall_peak = 0.0
	main._leap_was_active = false
	# Damage scale: 10% weapon per meter, roost cap 5m.
	check("thud tiny at normal jump",
		is_equal_approx(main._atlas_thud_damage(1.0, 14.0), 1.4))
	check("thud hefty at roost height",
		is_equal_approx(main._atlas_thud_damage(5.0, 26.0), 13.0))
	check("thud caps past roost height",
		is_equal_approx(main._atlas_thud_damage(9.0, 26.0), 13.0))
	check("thud scales with weapon",
		main._atlas_thud_damage(2.0, 8.0)
		< main._atlas_thud_damage(2.0, 26.0))
	# Sword in hand: thud slow rides the weapon.
	main._abilities.weapons.append(
		load("res://data/weapons/wooden_sword.tres").duplicate())
	# Stage foes: near enemy, far enemy, friend.
	var foe = null
	var far = null
	for r in main._rivals:
		if main._is_player_friend(r):
			continue
		if foe == null:
			foe = r
		elif far == null:
			far = r
	for r in [foe, far]:
		r.alive = true
		r.health = 500.0
		r.health_node.health = 500.0
		r.health_node.armor = 0.0
		r.health_node.shield = 0.0
		r.set_meta("stun_left", 0.0)
		if r.brain:
			r.brain.enabled = false
	foe.global_position = main._player.global_position \
		+ Vector3(2, 0, 0)
	far.global_position = main._player.global_position \
		+ Vector3(10, 0, 0)
	# Stage at a known height: spawn terrain can sit below
	# y=0, where the _fall_peak > 0 landing sentinel never
	# fires. Exact 1.0m / 0.3m drops below either way.
	var base_y := maxf(main._player.global_position.y, 1.0)
	for body in [main._player, foe, far]:
		body.global_position = Vector3(
			body.global_position.x, base_y,
			body.global_position.z)
	var hp_before: float = foe.health_node.health
	var far_hp: float = far.health_node.health
	# Plain landing through the real landing tick.
	main._leap_was_active = false
	main._fall_peak = main._player.global_position.y + 1.0
	main._process(0.016)
	check("plain landing thud damages near enemy",
		foe.health_node.health < hp_before,
		[hp_before, foe.health_node.health, main._class_id,
			main._player.is_on_floor(), foe.rival_name,
			main._is_player_friend(foe),
			foe.global_position.distance_to(
				main._player.global_position),
			main._fall_peak])
	check("thud one slow stack, no stun",
		int(foe.get_meta("slow_stacks", 0)) == 1
		and is_equal_approx(
			float(foe.get_meta("slow_mult", 1.0)), 0.85)
		and float(foe.get_meta("stun_left", 0.0)) == 0.0,
		[foe.get_meta("slow_stacks", 0),
			foe.get_meta("slow_mult", 1.0),
			foe.get_meta("stun_left", 0.0)])
	check("thud far enemy untouched",
		far.health_node.health == far_hp
		and int(far.get_meta("slow_stacks", 0)) == 0)
	# Step-down below min drop: no thud.
	hp_before = foe.health_node.health
	main._leap_was_active = false
	main._fall_peak = main._player.global_position.y + 0.3
	main._process(0.016)
	check("step down no thud",
		foe.health_node.health == hp_before,
		[hp_before, foe.health_node.health])
	# Held visual attaches (creator body joint lookup).
	main._refresh_player_weapon()
	var anim: Node = main._body_anim(main._player)
	check("held weapon visual attaches",
		anim != null and anim.held.node != null
		and anim.held.shown == str(main._best_weapon().title),
		[str(main._best_weapon().title),
			main._player.get_node_or_null(
				"Visual/Character/Rig/ArmR"),
			main._player.find_child("ArmR", true, false)])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

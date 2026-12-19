extends SceneTree
## Atlas stun not working (Micheal 2026-12-19): behavior,
## not meta. A stunned rival must not move, swing, or fire
## its class kit for the stun window, then recover. A
## player stunned by rival Atlas must not move or attack
## for the window, then recover. Far/unstunned controls
## prove the checks can pass.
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
	for i in 10:
		await physics_frame
	main._level = 3
	main._player._dash_cooldown = 0.0
	var foe = main._rivals[0]
	main._rival_entry(foe.rival_name)["disposition"] = "enemy"
	foe.alive = true
	foe.health = 1000.0
	foe.health_node.health = 1000.0
	foe.health_node.max_health = 1000.0
	foe.set_meta("stun_left", 0.0)
	foe.set_meta("level", 3)
	foe.set_meta("kit_cd", 0.25)
	foe.set_meta("kit_last_action", "")
	if foe.brain: foe.brain.enabled = true
	foe.global_position = main._player.global_position + Vector3(2, 0.2, 0)
	foe.velocity = Vector3.ZERO
	main._player_health.health = main._max_health
	var player_hp: float = main._player_health.health
	main._on_dash()
	# Bash lands at 0.18s; sample the stun window after it.
	await create_timer(0.3).timeout
	check("bash stun applied", float(foe.get_meta("stun_left", 0.0)) > 0.3,
		foe.get_meta("stun_left", 0.0))
	player_hp = main._player_health.health
	var foe_at: Vector3 = foe.global_position
	var brain_ever_on := false
	for i in 30:
		await physics_frame
		if foe.brain and foe.brain.enabled \
				and float(foe.get_meta("stun_left", 0.0)) > 0.0:
			brain_ever_on = true
	var moved: float = Vector2(foe.global_position.x - foe_at.x,
		foe.global_position.z - foe_at.z).length()
	check("stunned rival does not move", moved < 0.35, moved)
	check("stunned rival brain stays off", not brain_ever_on)
	check("stunned rival does not hurt player",
		main._player_health.health >= player_hp,
		[player_hp, main._player_health.health])
	check("stunned rival kit does not fire",
		str(foe.get_meta("kit_last_action", "")) == "",
		foe.get_meta("kit_last_action", ""))
	# Recovery positive control: stun expires, brain back.
	for i in 240:
		await physics_frame
		if float(foe.get_meta("stun_left", 0.0)) <= 0.0:
			break
	await create_timer(0.2).timeout
	check("rival recovers after stun",
		foe.brain != null and foe.brain.enabled,
		foe.get_meta("stun_left", 0.0))
	# Player side: rival Atlas bash stuns the player.
	foe.global_position = main._player.global_position + Vector3(2, 0.2, 0)
	foe.set_meta("kit_cd", 0.0)
	foe.set_meta("kit_last_action", "")
	main._player.set_meta("stun_left", 0.0)
	# Stun ICD (2026-12-19): an earlier kit bash during
	# the recovery wait may have started the player's
	# freedom window; stage a clean body for this check.
	main._player.set_meta("stun_icd_left", 0.0)
	var arch: String = main._rival_archetype(0)
	main._rival_class_ability(foe, arch)
	check("rival atlas bash stuns player",
		float(main._player.get_meta("stun_left", 0.0)) > 0.5,
		[arch, main._player.get_meta("stun_left", 0.0),
		foe.get_meta("kit_last_action", "")])
	var player_at: Vector3 = main._player.global_position
	Input.action_press("move_forward")
	for i in 30:
		await physics_frame
	Input.action_release("move_forward")
	var player_moved: float = Vector2(
		main._player.global_position.x - player_at.x,
		main._player.global_position.z - player_at.z).length()
	check("stunned player does not move", player_moved < 0.35,
		player_moved)
	# Attack refused while stunned: foe HP unchanged.
	foe.global_position = main._player.global_position + Vector3(1.5, 0.2, 0)
	# Bleed from the earlier exchange ticks on its own;
	# clear it so only a fresh swing can move foe HP.
	var foe_status: Node = foe.get_node_or_null("StatusEffects")
	if foe_status:
		foe_status._entries.clear()
		foe_status.stacks.clear()
		foe_status._dps.clear()
	var foe_hp: float = foe.health_node.health
	main._attack_cooldown = 0.0
	main._on_attack()
	await create_timer(0.3).timeout
	check("stunned player does not attack",
		foe.health_node.health >= foe_hp,
		[foe_hp, foe.health_node.health])
	# Recovery: expiry lets the player move again.
	for i in 240:
		await physics_frame
		if float(main._player.get_meta("stun_left", 0.0)) <= 0.0:
			break
	player_at = main._player.global_position
	Input.action_press("move_forward")
	for i in 30:
		await physics_frame
	Input.action_release("move_forward")
	player_moved = Vector2(
		main._player.global_position.x - player_at.x,
		main._player.global_position.z - player_at.z).length()
	check("player recovers after stun", player_moved > 0.5,
		player_moved)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

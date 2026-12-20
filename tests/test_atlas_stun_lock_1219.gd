extends SceneTree
## Atlas stun locking (Micheal 2026-12-19): chained
## bash/leap stuns refreshed stun_left forever, no ICD,
## so two sources (or slam-stun 2s on a 3s dash plus
## leap) locked a body permanently. Stun gate: one
## stun, then an ICD window with real freedom, then
## stun works again. Behavior, not meta alone.
var failures := 0
var passes := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)
func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
	for i in 10:
		await physics_frame
	main._level = 3
	var foe = main._rivals[0]
	main._rival_entry(foe.rival_name)["disposition"] = "enemy"
	foe.alive = true
	foe.health = 10000.0
	foe.health_node.health = 10000.0
	foe.health_node.max_health = 10000.0
	foe.set_meta("stun_left", 0.0)
	foe.set_meta("stun_icd_left", 0.0)
	if foe.brain: foe.brain.enabled = true
	foe.global_position = main._player.global_position \
		+ Vector3(2, 0.2, 0)
	# First bash stuns (positive control).
	main._shield_bash()
	check("first bash stuns",
		float(foe.get_meta("stun_left", 0.0)) > 0.5,
		foe.get_meta("stun_left", 0.0))
	# Near expiry, second source bashes: no refresh.
	foe.set_meta("stun_left", 0.2)
	foe.global_position = main._player.global_position \
		+ Vector3(2, 0.2, 0)
	main._shield_bash()
	check("second bash does not refresh stun",
		float(foe.get_meta("stun_left", 0.0)) <= 0.3,
		foe.get_meta("stun_left", 0.0))
	# Stun expires, brain back: real freedom.
	for i in 120:
		await physics_frame
		if float(foe.get_meta("stun_left", 0.0)) <= 0.0:
			break
	await create_timer(0.25).timeout
	check("foe recovers brain on",
		foe.brain != null and foe.brain.enabled,
		foe.get_meta("stun_left", 0.0))
	# Still inside ICD: bash cannot re-stun yet.
	foe.global_position = main._player.global_position \
		+ Vector3(2, 0.2, 0)
	main._shield_bash()
	check("bash inside stun ICD does not stun",
		float(foe.get_meta("stun_left", 0.0)) <= 0.0,
		foe.get_meta("stun_left", 0.0))
	# ICD expires: stun works again (positive control).
	# Wait on the ICD clock itself, not wall time: under
	# load physics runs slower than real timers.
	for i in 600:
		if float(foe.get_meta("stun_icd_left", 0.0)) <= 0.0:
			break
		await physics_frame
	foe.global_position = main._player.global_position \
		+ Vector3(2, 0.2, 0)
	main._shield_bash()
	check("bash after ICD stuns again",
		float(foe.get_meta("stun_left", 0.0)) > 0.5,
		foe.get_meta("stun_left", 0.0))
	# Player side: rival bash chain cannot lock player.
	main._player.set_meta("stun_left", 0.0)
	main._player.set_meta("stun_icd_left", 0.0)
	foe.set_meta("stun_left", 0.0)
	foe.set_meta("stun_icd_left", 0.0)
	if foe.brain: foe.brain.enabled = true
	foe.set_meta("level", 3)
	foe.set_meta("kit_cd", 0.0)
	foe.global_position = main._player.global_position \
		+ Vector3(2, 0.2, 0)
	var arch: String = main._rival_archetype(0)
	main._rival_class_ability(foe, arch)
	check("rival bash stuns player",
		float(main._player.get_meta("stun_left", 0.0)) > 0.5,
		[arch, main._player.get_meta("stun_left", 0.0)])
	main._player.set_meta("stun_left", 0.2)
	foe.set_meta("kit_cd", 0.0)
	foe.global_position = main._player.global_position \
		+ Vector3(2, 0.2, 0)
	main._rival_class_ability(foe, arch)
	check("rival second bash does not refresh player stun",
		float(main._player.get_meta("stun_left", 0.0)) <= 0.3,
		main._player.get_meta("stun_left", 0.0))
	# Plain melee never stuns: only kit stuns do.
	main._player.set_meta("stun_left", 0.0)
	main._player.set_meta("stun_icd_left", 0.0)
	main._player_health.take_hit({"damage": 5.0,
		"kind": "slash", "mode": "melee",
		"team": "enemy", "from": foe})
	await process_frame
	check("plain melee hit does not stun player",
		float(main._player.get_meta("stun_left", 0.0)) <= 0.0,
		main._player.get_meta("stun_left", 0.0))
	print("ATLAS STUN LOCK ", passes, " PASS ",
		failures, " FAIL")
	quit(1 if failures else 0)

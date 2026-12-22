extends SceneTree
## Round one hundred twenty-three (Micheal
## 2026-12-22): Wheatley expressive sounds,
## bubbles, look, facing, shoot; Vesta ascension
## removes CC; Merlin blink cleanses.
## CC = stun, root/slow slot, stacking slows,
## monk slows, chakram slow, sword-bleed slow.
## Vesta sheds CC; round 124 added all DoTs.
## Merlin cleanse sheds CC and bleed/poison.
var failures := 0
var passes := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)
func _cc(body: Node) -> void:
	body.set_meta("stun_left", 2.0)
	body.set_meta("slow_left", 3.0)
	body.set_meta("slow_amount", 0.9)
	body.set_meta("trap_slow_left", 2.0)
	body.set_meta("fire_slow_left", 2.0)
	body.set_meta("monk_kick_slow_left", 2.0)
	body.set_meta("monk_melee_slow_left", 2.0)
	body.set_meta("chakram_slow_stacks", [0.5, 0.5])
	var se: Node = body.get_node_or_null("StatusEffects")
	if se == null:
		se = load("res://addons/status_effects/status_effects.gd").new()
		se.name = "StatusEffects"
		body.add_child(se)
	if se:
		se.apply_stack("bleed", 2.0, 5.0, null, 5, true)
		se.apply_stack("poison", 2.0, 5.0, null, 5, false)
func _cc_gone(body: Node) -> bool:
	return float(body.get_meta("stun_left", 0.0)) <= 0.0 \
		and float(body.get_meta("slow_left", 0.0)) <= 0.0 \
		and float(body.get_meta("trap_slow_left", 0.0)) <= 0.0 \
		and float(body.get_meta("fire_slow_left", 0.0)) <= 0.0 \
		and float(body.get_meta("monk_kick_slow_left", 0.0)) <= 0.0 \
		and float(body.get_meta("monk_melee_slow_left", 0.0)) <= 0.0 \
		and (body.get_meta("chakram_slow_stacks", []) as Array).is_empty() \
		and float(body.get_meta("slow_mult", 1.0)) >= 0.99
func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main._meta.victories_by_difficulty = {"0": 1, "1": 1, "2": 1}
	main._meta.difficulty = 3
	main._meta.companion_choice = "orby"
	if "companion" not in main._meta.unlocks:
		main._meta.unlocks.append("companion")
	main._reset_run(false)
	main._start_run("healer")
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	main._level = 7
	_cc(main._player)
	main._vesta_ascent()
	check("Vesta ascension removes CC", _cc_gone(main._player))
	var se: Node = main._player.get_node_or_null("StatusEffects")
	# Round 124 superseded CC-only: ascension
	# clears all DoTs as well.
	check("Vesta ascension clears bleed damage",
		se != null and int(se.stacks.get("bleed", 0)) == 0)
	# Merlin blink cleanses CC and DoTs.
	main._class_id = "mage"
	_cc(main._player)
	main._class_dash_tech()
	check("Merlin blink removes CC", _cc_gone(main._player))
	check("Merlin blink cleanses bleed and poison",
		se != null and int(se.stacks.get("bleed", 0)) == 0
		and int(se.stacks.get("poison", 0)) == 0,
		se.stacks if se else "no se")
	# Rival parity: Sable ascension, Koda blink.
	var Kit = load(
		"res://addons/rival_class_abilities/rival_class_abilities.gd")
	var sable: Node3D = null
	var koda: Node3D = null
	for rival in main._rivals:
		if str(rival.get_meta("archetype")) == "healer":
			sable = rival
		if str(rival.get_meta("archetype")) == "mage":
			koda = rival
	check("Sable and Koda present", sable != null and koda != null)
	if sable != null:
		_cc(sable)
		sable.set_meta("level", 7)
		sable.global_position = main._player.global_position + Vector3(5, 0, 0)
		var hooks: Dictionary = main._rival_kit_hooks()
		hooks["foe_candidates"] = func(_r): return [main._player]
		Kit.fire(sable, "healer", hooks)
		check("rival Vesta ascension removes CC",
			_cc_gone(sable))
	if koda != null:
		_cc(koda)
		koda.set_meta("level", 7)
		koda.global_position = main._player.global_position + Vector3(4.5, 0, 0)
		var khooks: Dictionary = main._rival_kit_hooks()
		khooks["foe_candidates"] = func(_r): return [main._player]
		Kit.fire(koda, "mage", khooks)
		var kse: Node = koda.get_node_or_null("StatusEffects")
		check("rival Merlin blink cleanses",
			_cc_gone(koda) and kse != null
			and int(kse.stacks.get("bleed", 0)) == 0)
	# Wheatley expressive: pure expression table.
	var Comp = load("res://addons/companions/companions.gd")
	var danger: Dictionary = Comp.expression("orby", "danger")
	var shoot: Dictionary = Comp.expression("orby", "shoot")
	var calm: Dictionary = Comp.expression("orby", "act")
	check("expression table distinct per event",
		not danger.is_empty() and not shoot.is_empty()
		and float(danger.get("pupil", 1.0))
			!= float(shoot.get("pupil", 1.0))
		and float(danger.get("lid", 0.0))
			!= float(calm.get("lid", 0.0)),
		[danger, shoot, calm])
	check("shoot and kill have lines and chirps",
		Comp.line("orby", "shoot", 1) != ""
		and Comp.line("orby", "kill", 1) != ""
		and not Comp.chirp("orby", "shoot").is_empty()
		and not Comp.chirp("orby", "kill").is_empty())
	# Player Orby look: smooth facing toward foe,
	# iris darts, bubble pops on danger.
	main._started = true
	main._revealed = true
	main._tick_player_autos(0.016)
	var orby: Node3D = null
	for o in main._orbitals:
		if o.name == "Orby":
			orby = o
	check("player Orby present", orby != null)
	if orby != null and sable != null:
		sable.global_position = main._player.global_position \
			+ Vector3(6, 0, 0)
		orby.global_position = main._player.global_position \
			+ Vector3(0, 2.1, 0)
		orby.rotation = Vector3.ZERO
		main.set_meta("orby_next", 0.0)
		main._player_health.health = main._max_health * 0.1
		for i in 12:
			main._tick_orby(0.05)
		var fwd: Vector3 = -orby.global_basis.z
		var to_foe: Vector3 = (sable.global_position
			- orby.global_position).normalized()
		check("Orby faces the action",
			fwd.dot(to_foe) > 0.5, [fwd, to_foe])
		var bubble := orby.get_node_or_null(
			"OrbyBubble") as Label3D
		check("Orby bubble pops expressive",
			bubble != null and bubble.visible
			and bubble.text != ""
			and bubble.scale.x > 1.05,
			[bubble.visible, bubble.text, bubble.scale]
				if bubble else "none")
		var iris := orby.get_node_or_null("OrbyIris") as Node3D
		check("Orby iris expressive scale",
			iris != null and absf(iris.scale.x - 1.0) > 0.05,
			iris.scale if iris else "none")
	var se_src := FileAccess.get_file_as_string(
		"res://addons/status_effects/status_effects.gd")
	check("bleed splatter round red droplets",
		se_src.contains("SphereMesh.new()")
		and se_src.contains("SHADING_MODE_UNSHADED"))
	var main_src := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("ascension button shows real cooldown",
		main_src.contains("vesta_ascent_cd"))
	print("passes: ", passes, " failures: ", failures)
	quit(1 if failures > 0 else 0)

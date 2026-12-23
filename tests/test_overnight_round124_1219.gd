extends SceneTree
## Round one hundred twenty-four (Micheal
## 2026-12-22 15:56 EST): "Atlas heroic leap
## also clears cc. Ascension clears All DoTs
## as well." Leap sheds CC only, DoTs keep
## ticking (he said CC). Ascension is now the
## full cleanse: CC plus bleed/poison/fire.
## Player and rival parity both.
var failures := 0
var passes := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)
func _cc(body: Node, stun: bool = true) -> void:
	body.set_meta("stun_left", 2.0 if stun else 0.0)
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
		se.apply_stack("fire", 2.0, 5.0, null, 5, false)
func _cc_gone(body: Node) -> bool:
	return float(body.get_meta("stun_left", 0.0)) <= 0.0 \
		and float(body.get_meta("slow_left", 0.0)) <= 0.0 \
		and float(body.get_meta("trap_slow_left", 0.0)) <= 0.0 \
		and float(body.get_meta("fire_slow_left", 0.0)) <= 0.0 \
		and float(body.get_meta("monk_kick_slow_left", 0.0)) <= 0.0 \
		and float(body.get_meta("monk_melee_slow_left", 0.0)) <= 0.0 \
		and (body.get_meta("chakram_slow_stacks", []) as Array).is_empty() \
		and float(body.get_meta("slow_mult", 1.0)) >= 0.99
func _dots(body: Node) -> Array:
	var se: Node = body.get_node_or_null("StatusEffects")
	if se == null:
		return [-1, -1, -1]
	return [int(se.stacks.get("bleed", 0)),
		int(se.stacks.get("poison", 0)),
		int(se.stacks.get("fire", 0))]
func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main._meta.victories_by_difficulty = {"0": 1, "1": 1, "2": 1}
	main._meta.difficulty = 3
	main._reset_run(false)
	main._start_run("healer")
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	main._level = 7
	# Ascension: CC and ALL DoTs go.
	_cc(main._player)
	main._vesta_ascent()
	check("ascension removes CC", _cc_gone(main._player))
	check("ascension clears all DoTs",
		_dots(main._player) == [0, 0, 0],
		_dots(main._player))
	# Atlas heroic leap through the real jump
	# button: CC shed, DoTs keep ticking. No
	# stun stamped: the button itself is gated
	# while stunned, same as ascension.
	main._class_id = "shield"
	# Ascension immunity would refuse the stamp:
	# the fixture ends the ascent first.
	main.set_meta("vesta_ascent_until", 0.0)
	main._player.set_meta("ascent_until", 0.0)
	main.set_meta("leap_cd", 0.0)
	_cc(main._player, false)
	main._on_jump()
	check("Atlas leap removes CC", _cc_gone(main._player))
	check("Atlas leap keeps DoTs ticking",
		_dots(main._player)[0] > 0
		and _dots(main._player)[1] > 0
		and _dots(main._player)[2] > 0,
		_dots(main._player))
	# Rival parity: Iris leap, Sable ascension.
	var Kit = load(
		"res://addons/rival_class_abilities/rival_class_abilities.gd")
	var iris: Node3D = null
	var sable: Node3D = null
	for rival in main._rivals:
		if str(rival.get_meta("archetype")) == "shield":
			iris = rival
		if str(rival.get_meta("archetype")) == "healer":
			sable = rival
	check("Iris and Sable present",
		iris != null and sable != null)
	if iris != null:
		_cc(iris)
		iris.set_meta("level", 7)
		iris.global_position = main._player.global_position \
			+ Vector3(6, 0, 0)
		var hooks: Dictionary = main._rival_kit_hooks()
		hooks["foe_candidates"] = func(_r): return [main._player]
		Kit.fire(iris, "shield", hooks)
		check("rival Atlas leap removes CC",
			_cc_gone(iris))
		check("rival Atlas leap keeps DoTs",
			_dots(iris)[0] > 0, _dots(iris))
	if sable != null:
		_cc(sable)
		sable.set_meta("level", 7)
		sable.global_position = main._player.global_position \
			+ Vector3(5, 0, 0)
		var shooks: Dictionary = main._rival_kit_hooks()
		shooks["foe_candidates"] = func(_r): return [main._player]
		Kit.fire(sable, "healer", shooks)
		check("rival ascension removes CC",
			_cc_gone(sable))
		check("rival ascension clears all DoTs",
			_dots(sable) == [0, 0, 0], _dots(sable))
	check("class text promises both",
		"Heroic Leap clears CC" in str(main.CLASSES["shield"]["desc"])
		and "ascension removes CC and all DoTs" in str(main.CLASSES["healer"]["desc"]),
		[main.CLASSES["shield"]["desc"],
			main.CLASSES["healer"]["desc"]])
	print("passes: ", passes, " failures: ", failures)
	quit(1 if failures > 0 else 0)

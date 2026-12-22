extends SceneTree
## Round one hundred twenty-five (Micheal
## 2026-12-22): Lilith dash vanish clears
## DoTs, so a bleed/poison/fire tick cannot
## instantly break the stealth she just
## entered. CC is not named and stays.
## Player and rival Nyx parity.
var failures := 0
var passes := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)
func _dots_on(body: Node) -> void:
	var se: Node = body.get_node_or_null("StatusEffects")
	if se == null:
		se = load("res://addons/status_effects/status_effects.gd").new()
		se.name = "StatusEffects"
		body.add_child(se)
	se.apply_stack("bleed", 2.0, 5.0, null, 5, true)
	se.apply_stack("poison", 2.0, 5.0, null, 5, false)
	se.apply_stack("fire", 2.0, 5.0, null, 5, false)
	body.set_meta("trap_slow_left", 2.0)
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
	main._start_run("phantom")
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	main._level = 7
	# Dash vanish through the real dash tech.
	_dots_on(main._player)
	main._class_dash_tech()
	check("dash vanish enters stealth",
		main._player_stealthed())
	check("dash vanish clears all DoTs",
		_dots(main._player) == [0, 0, 0],
		_dots(main._player))
	check("dash vanish leaves CC alone",
		float(main._player.get_meta(
			"trap_slow_left", 0.0)) > 0.0)
	# Rival Nyx veil parity.
	var Kit = load(
		"res://addons/rival_class_abilities/rival_class_abilities.gd")
	var nyx: Node3D = null
	for rival in main._rivals:
		if str(rival.get_meta("archetype")) == "phantom":
			nyx = rival
	check("Nyx present", nyx != null)
	if nyx != null:
		_dots_on(nyx)
		# Level 4: dash veil unlocked, shadow
		# step (jump tech, L5) not yet, so the
		# plan is the dash vanish itself.
		nyx.set_meta("level", 4)
		nyx.global_position = main._player.global_position \
			+ Vector3(5, 0, 0)
		var hooks: Dictionary = main._rival_kit_hooks()
		hooks["foe_candidates"] = func(_r): return [main._player]
		Kit.fire(nyx, "phantom", hooks)
		check("rival veil enters stealth",
			bool(nyx.get_meta("stealthed", false)))
		check("rival veil clears all DoTs",
			_dots(nyx) == [0, 0, 0], _dots(nyx))
		check("rival veil leaves CC alone",
			float(nyx.get_meta("trap_slow_left", 0.0)) > 0.0)
	check("class text promises vanish cleanse",
		"Dash vanish clears DoTs" in str(main.CLASSES["phantom"]["desc"]),
		main.CLASSES["phantom"]["desc"])
	print("passes: ", passes, " failures: ", failures)
	quit(1 if failures > 0 else 0)

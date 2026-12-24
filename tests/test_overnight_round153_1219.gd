extends SceneTree
## Round one hundred fifty-three (Micheal
## 2026-12-24): "pip instead of swords" and
## "pip shield stopped showing, probably due
## to that bug". Atlas Act 1 with Pip and
## Orbiting Blade Storm: companion and swords
## coexist in every spawn order, shield HUD
## reads every bubble pool beside them.

var failures := 0
var passes := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)

func near(a: float, b: float, eps: float = 0.01) -> bool:
	return absf(a - b) < eps

func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)

func names(main: Node) -> Array:
	var out: Array = []
	for orb in main._orbitals:
		out.append(str(orb.name) if is_instance_valid(orb) else "freed")
	return out

func count_named(main: Node, want: String) -> int:
	var n := 0
	for orb in main._orbitals:
		if not is_instance_valid(orb):
			continue
		if want == "SpectralBlade":
			if orb.get_child_count() == 6 \
					and orb.get_node_or_null("PipLeg") == null \
					and orb.get_node_or_null("OrbyIris") == null \
					and orb.get_node_or_null("WispSmoke") == null:
				n += 1
		elif want == "Pip":
			if orb.get_node_or_null("PipLeg") != null:
				n += 1
		elif want == "Orby":
			if orb.get_node_or_null("OrbyIris") != null:
				n += 1
		elif want == "Wisp":
			if orb.get_node_or_null("WispSmoke") != null:
				n += 1
		elif orb.name == want:
			n += 1
	return n

func is_blade(orb: Node) -> bool:
	return is_instance_valid(orb) \
		and orb.get_child_count() == 6 \
		and orb.get_node_or_null("PipLeg") == null \
		and orb.get_node_or_null("OrbyIris") == null \
		and orb.get_node_or_null("WispSmoke") == null

func clear_orbitals(main: Node) -> void:
	for orb in main._orbitals.duplicate():
		main._free_now(orb)
	main._orbitals.clear()

func coexistence(main: Node, familiar: String) -> bool:
	if main._orbitals.size() != 4:
		return false
	if count_named(main, familiar) != 1:
		return false
	if count_named(main, "SpectralBlade") != 3:
		return false
	for orb in main._orbitals:
		if not is_instance_valid(orb) or not orb.visible:
			return false
		if is_blade(orb):
			var off: Vector3 = orb.global_position \
				- main._player.global_position
			if not near(Vector2(off.x, off.z).length(),
					main.BLADE_ORBIT_RADIUS, 0.05):
				return false
			if not near(off.y, main.BLADE_ORBIT_HEIGHT, 0.05):
				return false
	return true

func shield_reads(main: Node) -> bool:
	main._update_phase(true, 0.0)
	var overlay: Panel = main.get_meta("shield_overlay")
	var gloss: ColorRect = main.get_meta(
		"shield_overlay_gloss")
	var label: Label = main.get_meta("hp_label")
	var bubble: float = main._player_health.bubble_total()
	var want_w := maxf(332.0 * clampf(
		bubble / maxf(main._max_health, 1.0),
		0.0, 1.0), 6.0) if bubble > 0.0 else 0.0
	return bubble > 0.0 and overlay.visible \
		and gloss.visible \
		and near(overlay.size.x, want_w) \
		and near(overlay.position.x + overlay.size.x, 462.0) \
		and near(overlay.size.y, 32.0) \
		and label.text.ends_with(
			"+%d" % int(ceil(bubble)))

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 3
	main._meta.victories = 1
	main._meta.victories_by_difficulty = {
		"0": 1, "1": 1, "2": 1, "3": 1}
	main._meta.rival_reroll_pending = false
	if not main._meta.unlocks.has("companion"):
		main._meta.unlocks.append("companion")
	main._meta.companion_choice = "pet"
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	main._started = true
	main._revealed = true
	main._run_over = false
	if main._panel:
		main._panel.visible = false
	main._level = 5
	main._recompute_stats(true)
	var blade_relic: Resource = null
	for relic in main._relics:
		if relic.id == "orbiting_blades":
			blade_relic = relic
	main._run_relics.clear()
	main._run_relic_affixes.clear()
	main._sync_relic_tree()
	main._grant_relic(blade_relic)
	check("atlas blade storm effect live",
		"orbiting_blades" in main._run_relics
		and main._effect("orbitals") >= 3.0,
		[main._run_relics, main._effect("orbitals")])

	# Exact report state: Atlas, Pip, Blade Storm.
	clear_orbitals(main)
	main._tick_player_autos(0.016)
	main._tick_player_autos(0.016)
	check("pip instead of swords reproduced fixed",
		coexistence(main, "Pip"), names(main))

	# Every companion beside the swords, fresh spawn.
	for pair in [["orby", "Orby"], ["pet", "Pip"],
			["sprite", "Wisp"]]:
		clear_orbitals(main)
		main._meta.companion_choice = pair[0]
		main.set_meta("sprite_next", 0.0)
		main._tick_player_autos(0.016)
		main._tick_player_autos(0.016)
		check("companion swords coexist " + pair[1],
			coexistence(main, pair[1]), names(main))

	# Blades first, companion returns after.
	main._meta.companion_choice = "pet"
	clear_orbitals(main)
	main._endless_companion_down = true
	main._tick_player_autos(0.016)
	var blades_first: bool = main._orbitals.size() == 3 \
		and count_named(main, "SpectralBlade") == 3 \
		and count_named(main, "Pip") == 0
	main._endless_companion_down = false
	main._tick_player_autos(0.016)
	check("blades first pip returns swords stay",
		blades_first and coexistence(main, "Pip"),
		names(main))

	# Familiar first, relic granted after.
	main._run_relics.clear()
	main._run_relic_affixes.clear()
	main._sync_relic_tree()
	clear_orbitals(main)
	main._tick_player_autos(0.016)
	var pip_first: bool = main._orbitals.size() == 1 \
		and count_named(main, "Pip") == 1
	main._grant_relic(blade_relic)
	main._tick_player_autos(0.016)
	check("pip first swords join pip stays",
		pip_first and coexistence(main, "Pip"),
		names(main))

	# Repeated ticks never duplicate either side.
	for i in 8:
		main._tick_player_autos(0.016)
	check("repeated ticks exact registry",
		coexistence(main, "Pip"), names(main))

	# Live rival Pip owns the sibling name Pip.
	# Player familiar identity must not ride the
	# node name or every tick inserts another Pip
	# and pops a sword (exact screenshot state).
	clear_orbitals(main)
	var rival_pip: Node3D = main._make_companion_familiar("pet")
	main.add_child(rival_pip)
	for i in 8:
		main._tick_player_autos(0.016)
	check("rival pip name collision swords stay",
		coexistence(main, "Pip")
		and is_instance_valid(rival_pip)
		and rival_pip.name == "Pip",
		[names(main), rival_pip.name])
	main._free_now(rival_pip)

	# Shield beside Pip and swords: every pool the
	# Atlas state can carry, full then damaged HP.
	var hp: Node = main._player_health
	hp.reset_bubbles_act_clean()
	hp.health = main._max_health
	main._health = hp.health
	hp.grant_bubble(20.0, "static")
	hp.grant_bubble(12.0, "dash_aegis")
	hp.grant_bubble(3.0, "crimson_aegis")
	hp.add_overheal(10.0)
	var shield_full := shield_reads(main)
	check("pip swords shield overlay full hp",
		coexistence(main, "Pip") and shield_full,
		[names(main), hp.bubble_total(),
			main.get_meta("hp_label").text])
	hp.health = main._max_health * 0.55
	main._health = hp.health
	var shield_damaged := shield_reads(main)
	check("pip swords shield overlay damaged hp",
		coexistence(main, "Pip") and shield_damaged,
		[names(main), hp.bubble_total(),
			main.get_meta("hp_label").text])

	# Swords still shred and instant-farm herbs.
	var foe: Node3D = null
	for rival in main._rivals:
		if main._rival_live(rival) and rival.alive:
			foe = rival
			break
	var shred := false
	if foe != null:
		var entry: Dictionary = main._rival_entry(
			main._rival_name_of(foe))
		entry["disposition"] = "enemy"
		foe.visible = true
		foe.health_node.invulnerable = false
		foe.health_node.reset_bubbles_act_clean()
		foe.global_position = \
			main._orbitals[1].global_position
		var foe_hp: float = foe.health_node.health \
			+ foe.health_node.bubble_total()
		main._player_autos_state["contact_gate"] = {}
		main._tick_player_autos(0.016)
		shred = foe.health_node.health \
			+ foe.health_node.bubble_total() < foe_hp
	var rng := RandomNumberGenerator.new()
	rng.seed = 153
	var herb: Node3D = main._make_node("herb",
		main._player.global_position.x + 1.0,
		main._player.global_position.z, rng)
	herb.global_position = main._player.global_position \
		+ Vector3(1, 0, 0)
	herb.set_meta("tier", 1)
	herb.item = main._items["herb"]
	main._nodes.append(herb)
	check("swords shred instant farm herbs",
		shred and main._effect("orbitals") > 0.0
		and main._class_instant_farms(herb),
		[shred, main._effect("orbitals")])

	# Act transition frees both, both respawn, and
	# an inherent/static shield reads again.
	main._cleanup_between_acts()
	main._clear_act_transients()
	hp.health = main._max_health
	main._health = hp.health
	main._tick_player_autos(0.016)
	hp.grant_bubble(20.0, "static")
	check("act transition pip swords shield respawn",
		coexistence(main, "Pip")
		and shield_reads(main),
		[names(main), hp.bubble_total(),
			main.get_meta("hp_label").text])

	# Endless companion down/revive beside swords,
	# shield read through both states.
	main._endless_companion_down = true
	main._tick_player_autos(0.016)
	var down_ok: bool = main._orbitals.size() == 3 \
		and count_named(main, "SpectralBlade") == 3 \
		and count_named(main, "Pip") == 0 \
		and shield_reads(main)
	main._endless_companion_down = false
	main._tick_player_autos(0.016)
	check("endless revive pip swords shield",
		down_ok and coexistence(main, "Pip")
		and shield_reads(main),
		[names(main), hp.bubble_total()])

	# Rival parity: companion registry and blade
	# registry are separate, both live at once.
	main._endless = true
	for i in main._rivals.size():
		if main._rival_live(main._rivals[i]):
			main._rival_relics[i] = ["orbiting_blades"]
	main._sync_rival_companions()
	main._tick_rival_relic_procs(0.016)
	main._tick_rival_companions(0.016)
	var rival_ok := false
	var rival_detail: Array = []
	for i in main._rivals.size():
		var rival: Node3D = main._rivals[i]
		if not main._rival_live(rival) or not rival.alive:
			continue
		var blades: Array = rival.get_meta(
			"relic_blades", [])
		var companions := 0
		for entry in main._rival_companions:
			if entry.get("owner") == rival \
					and is_instance_valid(entry.get("node")):
				companions += 1
		rival_detail.append([rival.rival_name,
			blades.size(), companions])
		if blades.size() == 3 and companions == 1:
			rival_ok = true
	check("rival companion swords coexist",
		rival_ok, rival_detail)

	# Nemesis bystander cleanup still parks the
	# rival and frees blades plus companion.
	var bystander: Node3D = null
	for rival in main._rivals:
		if main._rival_live(rival) and rival.alive:
			bystander = rival
			break
	if bystander != null:
		main._park_bystander(bystander)
	var parked_companions := 0
	for entry in main._rival_companions:
		if entry.get("owner") == bystander:
			parked_companions += 1
	check("nemesis bystander blades companion freed",
		bystander != null
		and not bystander.is_inside_tree()
		and (bystander.get_meta(
			"relic_blades", []) as Array).is_empty()
		and parked_companions == 0,
		[bystander != null, parked_companions])

	print("round153: %d PASS, %d FAIL" % [passes, failures])
	quit(1 if failures > 0 else 0)

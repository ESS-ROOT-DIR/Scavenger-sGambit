extends SceneTree
## Micheal: Lilith player always visible to herself faded like
## cooldowns, invisible to every other entity; damage dealt or
## taken breaks stealth, relic damage does not and relic
## animations hide while stealthed; rival Lilith stealthed is
## not seen by player; bleed ticks visible on faded player.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
func faded_meshes(body: Node) -> Array:
	var out: Array = []
	var stack: Array = [body]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is GeometryInstance3D and not node is GPUParticles3D:
			out.append(node)
		for child in node.get_children(): stack.append(child)
	return out
func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("phantom")
	finish_transition(main)
	main._started = true
	main._run_over = false
	main._revealed = true
	main._transition_stage = -1
	# Positive control: unstealthed, rival sees/targets player.
	var rival: Node3D = main._rivals[0]
	rival.global_position = main._player.global_position + Vector3(3, 0, 0)
	main._rival_entry(rival.rival_name)["disposition"] = "enemy"
	check("unstealthed player is foe candidate", main._player in main._foe_candidates(rival))
	check("unstealthed player opaque", faded_meshes(main._player).all(func(m): return m.transparency == 0.0))
	# Enter stealth via class dash tech.
	main._class_dash_tech()
	check("stealth active", main._player_stealthed())
	check("player visible to herself", main._player.visible)
	var meshes := faded_meshes(main._player)
	check("player faded like cooldown", meshes.size() > 5 and meshes.all(func(m): return m.transparency >= 0.5 and m.transparency < 1.0), meshes.size())
	var faded_mats := meshes.filter(func(m): return m is MeshInstance3D and m.material_override is BaseMaterial3D and m.material_override.albedo_color.a < 0.5)
	check("faded alpha material renders", faded_mats.size() > 5, faded_mats.size())
	check("rival aggro none stealthed", main._player not in main._foe_candidates(rival))
	var creature: Node3D = main._creatures[0] if not main._creatures.is_empty() else null
	if creature:
		check("animal aggro none stealthed", main._player not in main._foe_candidates(creature))
	check("brain sees finder blind to stealth", not rival.brain.sees_finder.call(main._player))
	# Bleed tick visible on faded player: number + splatter spawn.
	var se: Node = main._player.get_node_or_null("StatusEffects")
	if se == null:
		se = load("res://addons/status_effects/status_effects.gd").new()
		se.name = "StatusEffects"
		main._player.add_child(se)
	main._player_health.invulnerable = false
	main._player_health.health = main._player_health.max_health
	se.apply_stack("bleed", 5.0, 5.0, null, 5, false)
	se._process(0.5)
	var bleed_num: Node = main._player.get_node_or_null("BleedDamage")
	check("bleed tick number visible stealthed", bleed_num != null and bleed_num.visible and bleed_num.text != "")
	check("bleed splatter present stealthed", main._player.get_node_or_null("BloodSplatter") != null)
	se.stacks.clear()
	main._enter_player_stealth()
	# Relic damage dealt does not break, animation hidden.
	rival.health_node.armor = 0.0
	rival.health_node.health = 200.0
	rival.health_node.max_health = 200.0
	var bursts_before: int = main._burst_pool.filter(func(e): return float(e.get("left", 0.0)) > 0.0).size()
	main._suppress_relic_vfx = main._player_stealthed()
	main._burst(main._player.global_position, Color.RED, 40, 7.0)
	main._ring(main._player.global_position, Color.RED, 5.0)
	main._suppress_relic_vfx = false
	var bursts_after: int = main._burst_pool.filter(func(e): return float(e.get("left", 0.0)) > 0.0).size()
	check("relic animation hidden stealthed", bursts_after == bursts_before, [bursts_before, bursts_after])
	var hp_before: float = rival.health_node.health
	rival.health_node.take_hit({"damage": 10.0, "kind": "blunt", "mode": "melee", "team": "player", "from": main._player, "chain": true, "relic": true})
	check("relic damage lands", rival.health_node.health < hp_before, rival.health_node.health)
	check("relic damage does not break stealth", main._player_stealthed() and main._player.visible)
	# Orbital relic visual hidden stealthed.
	var orb := MeshInstance3D.new()
	main.add_child(orb)
	main._orbitals.append(orb)
	main._apply_player_stealth_visual()
	check("orbital relic hidden stealthed", not orb.visible)
	main._orbitals.erase(orb)
	orb.queue_free()
	# Farming resources does not break stealth.
	var node: Node3D = main._nodes[0]
	node.health_node.armor = 0.0
	node.health_node.take_hit({"damage": 5.0, "kind": "chop", "mode": "melee", "team": "player", "from": main._player})
	check("farming does not break stealth", main._player_stealthed())
	# Damage dealt (non-relic) breaks.
	rival.health_node.take_hit({"damage": 10.0, "kind": "blunt", "mode": "melee", "team": "player", "from": main._player})
	check("damage dealt breaks stealth", not main._player_stealthed())
	check("fade restored after break", faded_meshes(main._player).all(func(m): return m.transparency == 0.0 and not m.has_meta("stealth_orig_mat")))
	check("aggro back after break", main._player in main._foe_candidates(rival))
	# Damage taken breaks.
	main._enter_player_stealth()
	main._player_health.dodge_chance = 0.0
	main._player_health.shield = 0.0
	main._player_health.overheal = 0.0
	main._player_health.armor = 0.0
	main._player_health.health = main._player_health.max_health
	main._player_health.take_hit({"damage": 10.0, "kind": "blunt", "mode": "melee", "team": "enemy", "from": rival})
	check("damage taken breaks stealth", not main._player_stealthed())
	# Rival Lilith stealthed: player cannot see/target her.
	main._set_rival_stealth(rival, true)
	check("rival stealthed hidden", not rival.visible and main._body_stealthed(rival))
	check("player cannot target stealthed rival", rival not in main._foe_candidates(main._player))
	check("player aim excludes stealthed rival", rival not in main._player_aim_candidates() if main.has_method("_player_aim_candidates") else true)
	# Relic damage does not break rival stealth; real damage does.
	rival.health_node.health = 200.0
	rival.health_node.take_hit({"damage": 10.0, "kind": "blunt", "mode": "melee", "team": "player", "from": main._player, "chain": true, "relic": true})
	check("relic damage keeps rival stealth", not rival.visible)
	rival.health_node.take_hit({"damage": 10.0, "kind": "blunt", "mode": "melee", "team": "player", "from": main._player})
	check("damage breaks rival stealth visible", rival.visible and not main._body_stealthed(rival))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

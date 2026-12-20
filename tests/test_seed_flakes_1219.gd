extends SceneTree
## Seed-flake pin (2026-12-19): the unseen-foe, shield-slam
## and starfall scaffold checks failed together on some
## suite runs and were filed as timing flakes under CPU
## contention. Mechanism, reproduced 2026-12-19 (run 2 of 3:
## all three FAIL, 515/518): a fresh save rolls world_seed
## with randi(), RivalState.assign shuffles dispositions
## from that seed, and rivals[0] (Iris) lands friendly or
## neutral on roughly 3 runs in 10. Friendly/neutral rivals
## never hunt the player, so the player is absent from
## target_candidates and the old player_seen=true sentinel
## read absent as seen. A friendly Iris is spared and
## shielded by the shield slam by law, and the healer dash
## shields her +50 so the starfall star soaks into the
## bubble. None of it is timing. This pin proves the roll
## varies, the disposition law behind each failure, and
## that pinning disposition + bubble state makes each
## check deterministic. Scaffold checks pin and restore.
const RivalState := preload("res://game/rival_state.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _candidate(main: Node3D, rival: Node3D) -> Dictionary:
	for cand in rival.brain.target_candidates.call():
		if cand["node"] == main._player:
			return cand
	return {}

func _init() -> void:
	# The roll itself: Iris really can land every way the
	# scaffold checks assumed she could not.
	var iris_kinds := {}
	for seed_value in range(1, 201):
		iris_kinds[str(RivalState.assign(seed_value)
			.get("Iris", ""))] = true
	check("iris disposition rolls with world seed",
		iris_kinds.has("friendly") and iris_kinds.has("neutral")
		and iris_kinds.has("enemy"), iris_kinds.keys())
	var split_ok := true
	for seed_value in range(1, 51):
		var counts := {"friendly": 0, "neutral": 0,
			"enemy": 0, "nemesis": 0}
		for kind in RivalState.assign(seed_value).values():
			counts[str(kind)] = int(counts[str(kind)]) + 1
		split_ok = split_ok and counts == {"friendly": 1,
			"neutral": 2, "enemy": 6, "nemesis": 1}
	check("disposition split 1/2/6/1 exact every seed", split_ok)
	check("assign deterministic per seed, varies across",
		RivalState.assign(4242) == RivalState.assign(4242)
		and RivalState.assign(4242) != RivalState.assign(4243))

	var main: Node3D = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.build_act(0)
	await process_frame
	main._start_run("shield")
	main._transition_stage = -1
	main._transition_left = 0.0
	main._transition_queue.clear()
	main.build_act(0)
	await process_frame
	main._started = true
	main._run_over = false
	var rival: Node3D = main._rivals[0]
	rival.set_meta("nemesis_ally", false)
	rival.set_meta("stealthed", false)
	var entry: Dictionary = main._rival_entry(rival.rival_name)
	var disp_before := str(entry.get("disposition", "enemy"))

	# Unseen law per disposition, far apart (sight 25).
	rival.global_position = Vector3(50, 5, 50)
	main._player.global_position = Vector3(-50, 5, -50)
	entry["disposition"] = "enemy"
	var cand := _candidate(main, rival)
	check("enemy candidate present and unseen at distance",
		not cand.is_empty() and not bool(cand["seen"]), cand)
	check("sees finder false beyond sight",
		not rival.brain.sees_finder.call(main._player))
	entry["disposition"] = "friendly"
	check("friendly rival never hunts player candidate",
		_candidate(main, rival).is_empty())
	entry["disposition"] = "neutral"
	check("neutral rival never hunts player candidate",
		_candidate(main, rival).is_empty())
	entry["disposition"] = "nemesis"
	cand = _candidate(main, rival)
	check("nemesis candidate present and unseen at distance",
		not cand.is_empty() and not bool(cand["seen"]), cand)
	# Positive control: close and high, the ray is clear.
	rival.global_position = Vector3(0, 50, 0)
	main._player.global_position = Vector3(5, 50, 0)
	check("sees finder true close with clear ray",
		rival.brain.sees_finder.call(main._player))

	# Shield slam per disposition, bubble state pinned.
	main._class_id = "shield"
	for disp in ["enemy", "friendly", "neutral"]:
		entry["disposition"] = disp
		rival.health_node.health = 100.0
		rival.health_node.shield = 0.0
		rival.health_node.overheal = 0.0
		rival.health_node.invulnerable = false
		rival.health_node.dodge_chance = 0.0
		rival.global_position = \
			main._player.global_position + Vector3(2, 0, 0)
		main._shield_slam()
		if disp == "friendly":
			check("shield slam spares and shields friendly",
				rival.health_node.health == 100.0
				and rival.health_node.shield > 0.0,
				[rival.health_node.health,
					rival.health_node.shield])
		else:
			check("shield slam damages %s foe" % disp,
				rival.health_node.health < 100.0,
				rival.health_node.health)

	# Starfall star vs bubble: shielded foe soaks it whole
	# (the healer-dash cascade), unshielded foe takes it.
	main._class_id = "starfall"
	main._cam_yaw = 0.0
	# Star damage is phase-scaled and can crit (eclipse 50
	# crits past the 50 bubble); pin both.
	main.phase = "day"
	main._abilities.crit_chance = 0.0
	entry["disposition"] = "enemy"
	rival.global_position = \
		main._player.global_position + Vector3(0, 0, -5)
	rival.health_node.armor = 0.0
	rival.health_node.health = 1000.0
	rival.health_node.shield = 50.0
	rival.health_node.overheal = 0.0
	rival.health_node.invulnerable = false
	rival.health_node.dodge_chance = 0.0
	# Atlas deflect returns the star whole on a seed roll;
	# this check is bubble soak, not deflect.
	rival.health_node.deflect_projectile_chance = 0.0
	rival.health_node.projectile_immune = false
	main._star_timer = 0.0
	main._tick_new_classes(0.016)
	check("star soaks into bubble, health unmoved",
		rival.health_node.health == 1000.0
		and rival.health_node.shield < 50.0,
		[rival.health_node.health, rival.health_node.shield])
	rival.health_node.shield = 0.0
	main._star_timer = 0.0
	main._tick_new_classes(0.016)
	check("star damages unshielded foe, leaves starlight",
		rival.health_node.health < 1000.0
		and main._in_class_zone("starlight",
			rival.global_position),
		rival.health_node.health)

	entry["disposition"] = disp_before
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

extends SceneTree
## Round one hundred one (Micheal 2026-12-22
## 08:31 EST, beat Hell): ironwood and mithril
## not going in bag, mithril weapon blocked;
## invisible rivals everywhere in nemesis stage;
## more wolves, like two spawn if lucky.
var failures := 0
func check(n: String, ok: bool, d: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + n
		+ ("" if ok else " " + str(d)))
	if not ok: failures += 1
func _init() -> void:
	await process_frame
	var main: Node3D = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.build_act(3)
	await process_frame
	main._start_run("shield")
	main._transition_stage = -1
	main._transition_queue.clear()
	main._started = true
	main._revealed = true
	main._run_over = false
	main._panel.visible = false
	main._panel_id = ""
	paused = false
	main.act = 3
	# Bag: every distinct material/reagent type the
	# game can hand the player fits at once, so a
	# late ironwood/mithril stack is never refused
	# by a 12-stack cap under 26 item types.
	main._bag.counts.clear()
	main._bag.items.clear()
	var refused := 0
	for id in main._items:
		refused += main._bag.add(main._items[id], 3)
	check("bag holds every item type",
		refused == 0
		and main._bag.count("ironwood") == 3
		and main._bag.count("mithril") == 3,
		[refused, main._bag.max_slots,
			main._bag.slots_used()])
	check("bag cap covers catalog",
		main._bag.max_slots == 0
		or main._bag.max_slots >= main._items.size(),
		[main._bag.max_slots, main._items.size()])
	# Nemesis arena: exactly the nemesis (plus ally
	# if any) is live; bystanders are inert, never
	# invisible actors ticking kits/XP/foes.
	main._face_nemesis()
	await process_frame
	var bystanders: Array = []
	var live: Array = []
	for r in main._rivals:
		if bool(r.get_meta("arena_bystander", false)):
			bystanders.append(r)
		else:
			live.append(r)
	check("arena bystanders marked",
		not bystanders.is_empty() and live.size() <= 2,
		[bystanders.size(), live.size()])
	var wolf_far_at_spawn := 0.0
	var wolf_count_at_spawn := 0
	for c in main._creatures:
		if c.kind == "wolf" and c.alive:
			wolf_count_at_spawn += 1
			wolf_far_at_spawn = maxf(wolf_far_at_spawn,
				Vector2(c.global_position.x
					- main._player.global_position.x,
					c.global_position.z
					- main._player.global_position.z).length())
	var xp_before: Array = []
	for r in bystanders:
		xp_before.append(float(r.get_meta("xp", 0.0)))
		r.set_meta("kit_dash_cd", 0.0)
		r.set_meta("kit_jump_cd", 0.0)
	for i in 30:
		main._process(1.0 / 60.0)
		await physics_frame
	var inert := true
	for i in bystanders.size():
		var r: Node3D = bystanders[i]
		if r.visible or (r.brain and r.brain.enabled) \
				or float(r.get_meta("xp", 0.0)) \
					!= xp_before[i]:
			inert = false
	check("bystanders inert invisible", inert,
		bystanders.map(func(r): return [
			r.rival_name, r.visible,
			r.brain.enabled if r.brain else null,
			r.get_meta("xp", 0.0)]))
	var foe_leak := false
	for r in bystanders:
		if r in main._foe_candidates(main._player):
			foe_leak = true
		for foe in main._foe_candidates(r):
			foe_leak = true
	check("bystanders in no foe list", not foe_leak)
	# Wolves: a real pack spawns in the arena and
	# lands where the player can see it (spawn ring
	# 36m, old anchor centre-random put the pack
	# past the 44m creature cull half the seeds).
	var wolves: Array = []
	for c in main._creatures:
		if c.kind == "wolf" and c.alive:
			wolves.append(c)
	check("wolf pack spawns",
		wolf_count_at_spawn >= 9, wolf_count_at_spawn)
	var far := 0.0
	for w in wolves:
		far = maxf(far, Vector2(
			w.global_position.x - main._player.global_position.x,
			w.global_position.z - main._player.global_position.z
			).length())
	check("wolf pack in sight of spawn",
		wolf_far_at_spawn <= 40.0, wolf_far_at_spawn)
	print("failures: %d" % failures)
	quit(1 if failures else 0)

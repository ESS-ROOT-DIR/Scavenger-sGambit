extends SceneTree
func count(n: Node) -> int:
	var c := 1
	for ch in n.get_children(): c += count(ch)
	return c
func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var fails := 0
	var floors := [0, 1, 3, 6]
	for a in 4:
		main.build_act(a)
		var tier3 := 0
		var herbs := 0
		var mithril := 0
		var heartwood := 0
		for node in main._nodes:
			if int(node.get_meta("tier", 1)) >= 3: tier3 += 1
			if node.kind == "herb": herbs += 1
			if node.has_meta("mithril"): mithril += 1
			if node.has_meta("heartwood"): heartwood += 1
		# First scatter is exactly 110; extra grasses pass adds
		# 3x the first-pass herbs (herbs end at 4x first pass),
		# so non-herbs + herbs/4 == 110. Tier3 floor Acts2-4
		# always includes mithril and heartwood both.
		var ok: bool = tier3 >= floors[a] and herbs % 4 == 0 \
			and main._nodes.size() - herbs + herbs / 4 == 110 \
			and (a == 0 or (mithril >= 1 and heartwood >= 1))
		print(("PASS " if ok else "FAIL ") + "act %d tier3 %d floor %d total %d world %d" % [a+1, tier3, floors[a], count(main), count(main._world)])
		fails += 0 if ok else 1
		# Inject transients that used to survive into next act.
		var trap := MeshInstance3D.new(); main.add_child(trap); main._traps.append(trap)
		var label := Label3D.new(); main.add_child(label); main._popups.append({"node": label, "left": 9.0})
		var orb := MeshInstance3D.new(); main.add_child(orb); main._xp_orbs.append({"node": orb, "amount": 1})
	var clean_ok: bool = main._traps.size() == 1 # injected after act4, cleanup next build below
	main.build_act(0)
	# Traps/XP orbs freed and cleared; popups are a bounded
	# pool, so cleanup zeroes and hides every entry instead.
	clean_ok = main._traps.is_empty() and main._xp_orbs.is_empty() \
		and main._popups.all(func(e): return float(e.get("left", 0.0)) <= 0.0 \
			and (not is_instance_valid(e.get("node")) or not e["node"].visible))
	print(("PASS " if clean_ok else "FAIL ") + "transients freed between acts")
	fails += 0 if clean_ok else 1
	print("act cleanup pin: %d PASS %d FAIL" % [5-fails, fails])
	quit(1 if fails else 0)

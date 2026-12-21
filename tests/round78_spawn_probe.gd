extends SceneTree
func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 2
	for act in [1,2,3]:
		var tot := {"iron":0,"mithril":0,"ironwood":0,"heartwood":0,"nodes":0}
		var mins := {"iron":99,"mithril":99}
		var maxs := {"iron":0,"mithril":0}
		for seed_i in 12:
			main.run_seed = 1000 + seed_i * 7919
			main._reset_run(false)
			main._transition_stage = -1
			main.build_act(act)
			var c := {"iron":0,"mithril":0,"ironwood":0,"heartwood":0,"nodes":main._nodes.size()}
			for n in main._nodes:
				if n.has_meta("mithril"): c.mithril += 1
				elif n.kind == "iron": c.iron += 1
				if n.has_meta("ironwood"): c.ironwood += 1
				if n.has_meta("heartwood"): c.heartwood += 1
			for k in tot: tot[k] += c[k]
			mins.iron=mini(mins.iron,c.iron); maxs.iron=maxi(maxs.iron,c.iron)
			mins.mithril=mini(mins.mithril,c.mithril); maxs.mithril=maxi(maxs.mithril,c.mithril)
			print("act",act+1," seed",seed_i," ",c)
		print("ACT",act+1," avg iron ",float(tot.iron)/12," mithril ",float(tot.mithril)/12," ironwood ",float(tot.ironwood)/12," heartwood ",float(tot.heartwood)/12," nodes ",float(tot.nodes)/12," iron range ",mins.iron,"-",maxs.iron," mithril range ",mins.mithril,"-",maxs.mithril)
	quit(0)

extends SceneTree
## Bisect Act2 CPU: godot --headless --fixed-fps 60 -s tests/perf_act2_bisect.gd -- <act> <variant> <frames>
## variants: base nobrain nonav norivalbrain nocreaturebrain norivals nocreatures noanim
## nocreatureanim nocreaturemotor nocreatureprocess nocreaturecombat

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var act := int(args[0]) if args.size() > 0 else 1
	var variant := str(args[1]) if args.size() > 1 else "base"
	var frames := int(args[2]) if args.size() > 2 else 600
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.drafted_relics = []
	main._meta.kept_relic = {}
	main._meta.class_relics = {}
	main._reset_run(false)
	main._transition_stage = -1
	main._transition_left = 0.0
	main.build_act(act)
	main._started = true
	main._revealed = true
	main._panel.visible = false
	main._panel_id = ""
	paused = false
	match variant:
		"nobrain":
			for b in main._rivals + main._creatures:
				if b.brain: b.brain.enabled = false
		"norivalbrain":
			for b in main._rivals:
				if b.brain: b.brain.enabled = false
		"nocreaturebrain":
			for b in main._creatures:
				if b.brain: b.brain.enabled = false
		"nonav":
			for b in main._rivals + main._creatures:
				var nav: Node = b.get_node_or_null("Navigator")
				if nav: nav.grid = null
				if b.brain: b.brain.navigator = null
		"norivals":
			for b in main._rivals:
				b.process_mode = Node.PROCESS_MODE_DISABLED
				if b.brain: b.brain.enabled = false
		"nocreatures":
			for b in main._creatures:
				b.process_mode = Node.PROCESS_MODE_DISABLED
				if b.brain: b.brain.enabled = false
		"noanim":
			for b in main._rivals + main._creatures:
				var anim: Node = main._body_anim(b)
				if anim: anim.set_process(false)
		"nocreatureanim":
			for b in main._creatures:
				var anim: Node = main._body_anim(b)
				if anim: anim.set_process(false)
		"nocreaturemotor":
			for b in main._creatures:
				b.set_physics_process(false)
		"nocreatureprocess":
			for b in main._creatures:
				b.set_process(false)
				var anim: Node = main._body_anim(b)
				if anim: anim.set_process(false)
		"nocreaturecombat":
			for b in main._creatures:
				if b.attacker: b.attacker.set_physics_process(false)
				if b.health_node: b.health_node.set_physics_process(false)
	await physics_frame
	var times: Array = []
	for f in frames:
		if f % 600 == 0:
			main._player_health.health = main._max_health
		var t0 := Time.get_ticks_usec()
		await physics_frame
		await process_frame
		times.append(Time.get_ticks_usec() - t0)
		# Re-assert variant: main ticks re-enable brains (bats, rabbits).
		if variant in ["nobrain", "norivalbrain", "nocreaturebrain"] and f % 30 == 0:
			var bodies: Array = main._rivals + main._creatures
			if variant == "norivalbrain": bodies = main._rivals
			if variant == "nocreaturebrain": bodies = main._creatures
			for b in bodies:
				if b.brain: b.brain.enabled = false
		# LOD tick re-enables near body/anim process every 250ms.
		if variant in ["noanim", "nocreatureanim", "nocreatureprocess"] and f % 10 == 0:
			var bodies2: Array = main._rivals + main._creatures \
				if variant == "noanim" else main._creatures
			for b in bodies2:
				if variant == "nocreatureprocess": b.set_process(false)
				var anim: Node = main._body_anim(b)
				if anim: anim.set_process(false)
	times.sort()
	var sum := 0
	for t in times: sum += int(t)
	print("BISECT act=", act + 1, " variant=", variant,
		" avg_ms=%.2f" % (sum / 1000.0 / frames),
		" p50_ms=%.2f" % (int(times[frames / 2]) / 1000.0),
		" p95_ms=%.2f" % (int(times[int(frames * 0.95)]) / 1000.0),
		" worst_ms=%.2f" % (int(times[-1]) / 1000.0),
		" nav_cache=", main._nav_grid._walk_cache.size() if main._nav_grid else -1)
	quit(0)

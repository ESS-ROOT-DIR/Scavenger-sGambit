extends SceneTree
func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 2
	main._reset_run(false)
	main._transition_stage = -1
	main.build_act(1)
	main._started = true
	main._panel.visible = false
	main._panel_id = ""
	main._revealed = false
	main._reveal_act()
	paused = false
	for r in main._rivals:
		r.set_meta("level",5); main._apply_rival_mobility(r,r.class_id,5)
	var stats := {}
	for r in main._rivals:
		stats[r.name] = {"arch": r.class_id, "flips":0,"prev_vy":0.0,"air":0,"climb":0,"min_pen":9.0,"max_pen":-9.0,"stuck":0,"last":r.global_position,"dist":0.0,"y_range":[99.0,-99.0]}
	for f in 1200:
		await physics_frame
		for r in main._rivals:
			var s: Dictionary = stats[r.name]
			var vy: float = r.velocity.y
			if signf(vy) != signf(s.prev_vy) and absf(vy)>0.5 and absf(s.prev_vy)>0.5: s.flips += 1
			s.prev_vy = vy
			if not r.is_on_floor(): s.air += 1
			if r.climbing: s.climb += 1
			var pen: float = main._terrain.height_at(r.global_position.x,r.global_position.z)-r.global_position.y
			s.min_pen=minf(s.min_pen,pen); s.max_pen=maxf(s.max_pen,pen)
			s.dist += Vector2(r.global_position.x-s.last.x,r.global_position.z-s.last.z).length()
			if f%60==59:
				if Vector2(r.global_position.x-s.last.x,r.global_position.z-s.last.z).length()<0.2: s.stuck+=1
				s.last=r.global_position
			s.y_range[0]=minf(s.y_range[0],r.global_position.y); s.y_range[1]=maxf(s.y_range[1],r.global_position.y)
	for k in stats: print(k," ",stats[k])
	for r in main._rivals: print("END ",r.name," ",r.class_id," lvl",r.get_meta("level",0)," pos",r.global_position," climb",r.climbing," can",r.abilities.can_climb)
	quit(0)

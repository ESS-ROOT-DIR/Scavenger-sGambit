extends SceneTree
func _init() -> void:
	var checks := []
	var matches = load("res://game/matches.tscn").instantiate()
	root.add_child(matches)
	await process_frame
	checks.append(matches._seed >= 100000 and matches._seed <= 999999)
	var first: int = matches._seed
	var rerolled := false
	for i in 20:
		matches._seed = randi_range(100000, 999999)
		if matches._seed != first:
			rerolled = true
			break
	checks.append(rerolled)
	var RC = load("res://game/run_config.gd")
	checks.append(RC.derive_seed(123456, 0) == RC.derive_seed(123456, 0))
	checks.append(RC.derive_seed(123456, 0) != RC.derive_seed(654321, 0))
	checks.append(RC.parse_seed_code("") == -1)
	checks.append(matches._seed != 1)
	var fails := checks.count(false)
	print("endless seed pin: %d PASS %d FAIL" % [checks.size()-fails, fails])
	quit(1 if fails else 0)

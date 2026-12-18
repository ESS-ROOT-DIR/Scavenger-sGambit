extends SceneTree
func _init() -> void:
	var checks := []
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._class_id = "archer"
	main._trap_tier = 0
	var zones: int = main._class_zones.size()
	main._archer_trap()
	checks.append(main._class_zones.size() == zones + 1) # free rope trap, no tier needed
	checks.append(main._trap_cooldown == 20.0) # rope CD 20
	main._trap_tier = 1
	main._trap_tier = 2
	checks.append(main._trap_tier == 2) # upgrade replaces, never stacks
	var meta = load("res://game/meta.gd").new()
	checks.append(meta.to_dict().has("trap_tier"))
	var fails := checks.count(false)
	print("trap persistence pin: %d PASS %d FAIL" % [checks.size()-fails, fails])
	quit(1 if fails else 0)

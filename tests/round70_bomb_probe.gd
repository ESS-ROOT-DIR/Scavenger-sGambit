extends SceneTree
## Probe: ability bomb zero damage (Micheal
## 2026-12-21 10:09 EST). Rival pinned 2m from
## player, drop ability bomb, measure HP.
func _init() -> void:
	root.size = Vector2i(1600, 720)
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.drafted_relics = []
	main._meta.kept_relic = {}
	main._meta.class_relics = {}
	main._reset_run(false)
	main._transition_stage = -1
	main._transition_left = 0.0
	main._meta.difficulty = 3
	main.build_act(1)
	main._started = true
	main._revealed = true
	main._panel.visible = false
	main._panel_id = ""
	paused = false
	for i in 30:
		await physics_frame
	var rival: Node3D = main._rivals[0]
	rival.brain.enabled = true
	var p: Vector3 = main._player.global_position
	rival.global_position = p + Vector3(2.0, 0.5, 0)
	for i in 10:
		await physics_frame
		rival.global_position = p + Vector3(2.0, 0.5, 0)
		rival.velocity = Vector3.ZERO
	var hp0: float = rival.health_node.health
	print("PROBE rival=", rival.rival_name,
		" hp0=", hp0, " dist=",
		rival.global_position.distance_to(p),
		" foes=", main._foe_candidates(
			main._player).size(),
		" rival_in_foes=", rival in \
			main._foe_candidates(main._player))
	print("PROBE companions=", main._rival_companions.size(), " rivals=", main._rivals.size(), " kinds=", main._rival_companions.map(func(e): return e["kind"]))
	main._bomber_big_bomb()
	for i in 240:
		await physics_frame
		var pp: Vector3 = main._player.global_position + Vector3(0.09, 0, 0)
		pp.y = main._terrain.height_at(pp.x, pp.z)
		main._player.global_position = pp
	print("PROBE shield=", rival.health_node.shield, " blast_frac=", rival.health_node.blast_frac)
	print("PROBE hp_after=", rival.health_node.health,
		" dealt=", hp0 - rival.health_node.health)
	quit()

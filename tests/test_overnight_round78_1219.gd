extends SceneTree
## Round seventy-eight: iron/mithril dice audit plus
## Lilith only stuck Acts 2/3. Dice: iron 2/4/6%,
## tier3 0/2/6%, mithril floor guaranteed, iron had
## no floor and centre rejection left zero-iron maps.
## Lilith: shadow step buried uphill, climb gate
## centre ray missed tall corners, no progress
## watchdog, brain skip trusted refused walls.
const MatchLoops := preload("res://game/match_loops.gd")
const Rival := preload("res://game/rival.gd")
var failures := 0
func check(n: String, ok: bool, d: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + n + ("" if ok else " " + str(d)))
	if not ok: failures += 1
func _box(at: Vector3, size: Vector3, climb: bool) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	if climb: b.add_to_group("climbable")
	var s := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	s.shape = bx
	b.add_child(s)
	b.position = at
	root.add_child(b)
	return b
func _init() -> void:
	check("iron dice acts234",
		MatchLoops.iron_chance(1) == 0.02
		and MatchLoops.iron_chance(2) == 0.04
		and MatchLoops.iron_chance(3) == 0.06)
	check("mithril tier3 dice acts234",
		MatchLoops.tier3_chance(1) == 0.0
		and MatchLoops.tier3_chance(2) == 0.02
		and MatchLoops.tier3_chance(3) == 0.06)
	check("iron floor acts234",
		MatchLoops.iron_floor(1) >= 2
		and MatchLoops.iron_floor(2) >= 2
		and MatchLoops.iron_floor(3) >= 2)
	# Live scatter floors, one seed per act.
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 2
	for act in [1, 2, 3]:
		main.run_seed = 4242
		main._reset_run(false)
		main._transition_stage = -1
		main.build_act(act)
		var iron := 0
		var mithril := 0
		for n in main._nodes:
			if n.has_meta("mithril"): mithril += 1
			elif n.kind == "iron": iron += 1
		check("act%d iron floor live" % (act + 1), iron >= 2, iron)
		if act >= 2:
			check("act%d mithril floor live" % (act + 1),
				mithril >= 1, mithril)
	main.free()
	await physics_frame
	# Climb fan: tall wall diagonal refused, plain ok.
	_box(Vector3(0, -0.5, 0), Vector3(40, 1, 40), false)
	var tall := _box(Vector3(0, 2.5, -1), Vector3(6, 5, 2), true)
	var nyx: Node3D = Rival.new()
	nyx.setup("Nyx", Color.WHITE, "phantom", 0)
	root.add_child(nyx)
	nyx.global_position = Vector3(2.6, 0.2, 0.42)
	nyx.brain.enabled = true
	await physics_frame
	check("tall corner diagonal refused",
		not nyx._auto_climb_ok(Vector3(0.7, 0, -0.7).normalized()))
	tall.free()
	var plain := _box(Vector3(0, 1.5, -1), Vector3(6, 3, 2), true)
	nyx.global_position = Vector3(0, 0.2, 0.42)
	await physics_frame
	check("plain wall still ok",
		nyx._auto_climb_ok(Vector3(0, 0, -1)))
	# Watchdog: climbing two seconds, no gain, eject.
	nyx.abilities.can_climb = true
	nyx._set_climbing(true)
	nyx._climb_time = 2.1
	nyx._climb_start_y = nyx.global_position.y
	nyx._climb(Vector3(0, 0, -1), 0.016)
	check("climb watchdog ejects no-gain",
		not nyx.climbing and nyx._regrab >= 2.0,
		"%s %s" % [nyx.climbing, nyx._regrab])
	plain.free()
	nyx.free()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

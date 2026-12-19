extends SceneTree
## Spawn spaces verify: ring sized rivals + player per
## difficulty (Normal 4, Hard 6, Hell 8 including player,
## Nightmare 10), every actor on their own space.
## Run: godot --headless -s tests/test_spawn_spaces.gd

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._start_run("shield")
	main._transition_stage = -1
	for difficulty in [0, 1, 2, 3]:
		main._meta.difficulty = difficulty
		main.build_act(0)
		# Placement is the build contract: read it before a
		# physics frame can depenetrate a body off its space
		# (landmark/structure overlap is seed dependent).
		main._transition_stage = -1
		var want: int = [4, 6, 8, 10][difficulty]
		check("difficulty %d spawn spaces %d incl player"
			% [difficulty, want],
			main._spawns.size() == want
			and main._rivals.size() == want - 1,
			[main._spawns.size(), main._rivals.size()])
		# Distinct ring spaces, all on the ring radius.
		var distinct := true
		for i in main._spawns.size():
			if absf(main._spawns[i].length() - 36.0) > 0.01:
				distinct = false
			for j in range(i + 1, main._spawns.size()):
				if main._spawns[i].distance_to(main._spawns[j]) < 10.0:
					distinct = false
		check("difficulty %d spaces distinct on ring" % difficulty,
			distinct, main._spawns)
		# Player on space 0, each rival on their own space.
		var pp := Vector2(main._player.global_position.x,
			main._player.global_position.z)
		var placed := pp.distance_to(main._spawns[0]) < 1.0
		for i in main._rivals.size():
			var rp := Vector2(main._rivals[i].global_position.x,
				main._rivals[i].global_position.z)
			if rp.distance_to(main._spawns[i + 1]) > 1.0:
				placed = false
		check("difficulty %d player and rivals placed" % difficulty,
			placed)
	print("FAILURES ", failures)
	quit(1 if failures else 0)

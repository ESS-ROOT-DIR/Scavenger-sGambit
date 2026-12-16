extends SceneTree
const Sim := preload("res://game/river_crossing.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1
func frame(dir: Vector2i) -> Dictionary:
	return {"dir": dir, "axis": Vector2(dir), "a": false,
		"a_pressed": false, "b": false, "b_pressed": false}
func _init() -> void:
	var s := Sim.new_game(11, "normal")
	var y0: float = s["pos"].y
	var out: Dictionary = Sim.tick(s,
		[frame(Vector2i.UP)], 1.0 / 60.0)
	s = out["state"]
	check("hop advances", float(s["pos"].y) < y0, s["pos"])
	# Water collision costs life: river row, find dry x.
	s = Sim.new_game(11, "normal")
	s["pos"] = Vector2(0.5, 3.5)
	var logs: Array = Sim.lane_pattern(11)[2]
	var dry_x := -1.0
	for x in range(0, 15):
		var covered := false
		for span in logs:
			if float(x) >= float(span[0]) - 1.0 \
					and float(x) < float(span[0]) \
					+ float(span[1]) + 1.0:
				covered = true
		if not covered:
			dry_x = float(x) + 0.5
			break
	s["pos"] = Vector2(dry_x, 3.5)
	out = Sim.tick(s, [frame(Vector2i.ZERO)], 1.0 / 60.0)
	s = out["state"]
	check("water costs life", int(s["lives"]) == 2, s["lives"])
	# Far bank home bay scores.
	s = Sim.new_game(11, "normal")
	s["pos"] = Vector2(7.5, 1.5)
	# Stand on log first tick would die; hop straight home
	# from row1 by placing and hopping up in same tick:
	# row becomes 0 before river check.
	out = Sim.tick(s, [frame(Vector2i.UP)], 1.0 / 60.0)
	s = out["state"]
	check("home bay scores", int(s["score"]) > 200
		and s["homes"].size() == 1, s["score"])
	# Reset zeroes.
	var fresh := Sim.reset(s)
	check("reset zeroes", int(fresh["score"]) == 0
		and int(fresh["lives"]) == 3
		and fresh["homes"].is_empty())
	# Seed determinism.
	check("same seed identical",
		Sim.lane_pattern(11) == Sim.lane_pattern(11))
	check("different seed changes pattern",
		Sim.lane_pattern(11) != Sim.lane_pattern(99))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

extends SceneTree
const Sim := preload("res://game/pellet_maze.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1
func _init() -> void:
	var s := Sim.new_game(4, "normal")
	check("pellets exist", s["pellets"].size() > 100,
		s["pellets"].size())
	var start_x: float = s["player"].x
	for i in 60:
		Sim.tick(s, [{"dir": Vector2i(-1, 0)}], 1.0/60.0)
	check("player moves eats", s["player"].x != start_x
		and int(s["score"]) > 0, [s["player"], s["score"]])
	# Power pellet frightens, ghost edible.
	s["player"] = Vector2(1.5, 3.5)
	s["dir"] = Vector2i(1, 0)
	s["want_dir"] = Vector2i(1, 0)
	for i in 30:
		Sim.tick(s, [{"dir": Vector2i(1, 0)}], 1.0/60.0)
	check("power frightened", float(s["frightened"]) > 0.0,
		s["frightened"])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

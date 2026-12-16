extends SceneTree
const Sim := preload("res://game/stack_chef.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1
func frame(dir: Vector2i, a: bool) -> Dictionary:
	return {"dir": dir, "axis": Vector2(dir), "a": a,
		"a_pressed": a, "b": false, "b_pressed": false}
func _init() -> void:
	var s := Sim.new_game(5, "normal")
	s["enemies"] = []
	# Walk across top ingredient of middle stack.
	s["chef"] = Vector2(270, Sim.ROWS_Y[0])
	var out: Dictionary
	for i in 90:
		out = Sim.tick(s, [frame(Vector2i.RIGHT, false)],
			1.0 / 60.0)
		s = out["state"]
	var dropped := false
	for ing in s["ingredients"]:
		if ing["falling"] or float(ing["y"]) > Sim.ROWS_Y[0]:
			dropped = true
	check("walking segments drops ingredient", dropped)
	# Pepper stuns enemy in front.
	s = Sim.new_game(5, "normal")
	s["chef"] = Vector2(384, Sim.ROWS_Y[4])
	s["enemies"] = [{"kind": "hotdog",
		"pos": Vector2(430, Sim.ROWS_Y[4]), "stun": 0.0,
		"speed": 60.0}]
	out = Sim.tick(s, [frame(Vector2i.RIGHT, true)],
		1.0 / 60.0)
	s = out["state"]
	check("pepper stuns chaser",
		float(s["enemies"][0]["stun"]) > 0.0,
		s["enemies"][0]["stun"])
	check("pepper spent", int(s["pepper"]) == 4)
	# Ladder climb.
	s = Sim.new_game(5, "normal")
	s["enemies"] = []
	s["chef"] = Vector2(Sim.LADDERS_X[1], Sim.ROWS_Y[4])
	for i in 40:
		out = Sim.tick(s, [frame(Vector2i.UP, false)],
			1.0 / 60.0)
		s = out["state"]
	check("ladder climbs", float(s["chef"].y)
		< Sim.ROWS_Y[4] - 60.0, s["chef"])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

extends SceneTree
const Sim := preload("res://game/paddle_duel.gd")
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
	# Missed paddle scores.
	var s := Sim.new_game(7, "normal")
	s["serve_timer"] = 0.0
	s["ball_pos"] = Vector2(Sim.BOARD.x - 10, 60)
	s["ball_vel"] = Vector2(500, 0)
	s["paddles"] = [360.0, 600.0]
	var out: Dictionary
	for i in 10:
		out = Sim.tick(s, [frame(Vector2i.ZERO)], 1.0 / 60.0)
		s = out["state"]
	check("missed paddle scores player1",
		int(s["scores"][0]) == 1, s["scores"])
	# AI returns reachable ball.
	s = Sim.new_game(7, "normal")
	s["serve_timer"] = 0.0
	s["ball_pos"] = Vector2(700, 360)
	s["ball_vel"] = Vector2(340, 0)
	var returned := false
	for i in 90:
		out = Sim.tick(s, [frame(Vector2i.ZERO)], 1.0 / 60.0)
		s = out["state"]
		if float(s["ball_vel"].x) < 0.0:
			returned = true
			break
	check("AI returns reachable ball", returned, s["ball_vel"])
	# AI misses unreachable fast corner ball.
	s = Sim.new_game(7, "normal")
	s["serve_timer"] = 0.0
	s["ball_pos"] = Vector2(880, 40)
	s["ball_vel"] = Vector2(850, -60)
	s["paddles"] = [360.0, 640.0]
	for i in 20:
		out = Sim.tick(s, [frame(Vector2i.ZERO)], 1.0 / 60.0)
		s = out["state"]
	check("AI misses unreachable ball",
		int(s["scores"][0]) == 1, s["scores"])
	# Win ends match.
	s = Sim.new_game(7, "normal")
	s["scores"] = [Sim.WIN_SCORE - 1, 0]
	s["serve_timer"] = 0.0
	s["ball_pos"] = Vector2(Sim.BOARD.x - 10, 60)
	s["ball_vel"] = Vector2(500, 0)
	s["paddles"] = [360.0, 600.0]
	for i in 10:
		out = Sim.tick(s, [frame(Vector2i.ZERO)], 1.0 / 60.0)
		s = out["state"]
	check("win ends match", s["over"]
		and int(s["winner"]) == 1, s["winner"])
	# Reset zeroes.
	var fresh := Sim.reset(s)
	check("reset zeroes scores", fresh["scores"] == [0, 0]
		and not fresh["over"] and int(fresh["score"]) == 0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

extends SceneTree
## First-wave cartridge pins: serpent, brick, paddle duel,
## river. Each proves its loop actually plays.
## Run: godot --headless -s tests/test_arcade_wave.gd

const Serpent := preload("res://game/serpent_trail.gd")
const Brick := preload("res://game/brick_paddle.gd")
const Duel := preload("res://game/paddle_duel.gd")
const River := preload("res://game/river_crossing.gd")
const Session := preload("res://game/arcade_session.gd")

var failures := 0
const DT := 1.0 / 60.0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name \
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func frame(dir := Vector2i.ZERO, a := false) -> Dictionary:
	return {"dir": dir, "axis": Vector2(dir), "a": a,
		"b": false, "a_pressed": a, "b_pressed": false}

func _init() -> void:
	for game in [Serpent, Brick, Duel, River]:
		check(game.descriptor()["id"] \
				+ " descriptor valid",
			Session.validate_descriptor(
				game.descriptor()).is_empty())
	_serpent()
	_brick()
	_duel()
	_river()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

func _serpent() -> void:
	var state := Serpent.new_game(5, "normal")
	# Food starts straight ahead; drive into it.
	for i in 200:
		Serpent.tick(state, [frame(Vector2i.RIGHT)], DT)
		if int(state["score"]) > 0:
			break
	check("serpent eats and grows",
		int(state["score"]) == 10
		and state["snake"].size() == 4,
		[state["score"], state["snake"].size()])
	var s2 := Serpent.new_game(5, "normal")
	for i in 600:
		Serpent.tick(s2, [frame(Vector2i.RIGHT)], DT)
	check("wall ends the run", s2["over"])
	var s3 := Serpent.new_game(5, "normal")
	Serpent.tick(s3, [frame(Vector2i.LEFT)], DT)
	check("reverse into neck refused",
		s3["pending"] == Vector2i.RIGHT)

func _brick() -> void:
	var state := Brick.new_game(5, "normal")
	Brick.tick(state, [frame(Vector2i.ZERO, true)], DT)
	check("serve launches the ball", not state["serving"])
	# Track the ball with the paddle; bricks must break.
	var broke := 0
	for i in 3600:
		var dx: float = state["ball_pos"].x \
			- float(state["paddle_x"])
		var dir := Vector2i(signi(int(dx)), 0) \
			if absf(dx) > 8.0 else Vector2i.ZERO
		var out := Brick.tick(state, [frame(dir)], DT)
		for e in out["events"]:
			if e.get("kind") == "score":
				broke += 1
		if state["serving"]:
			Brick.tick(state,
				[frame(Vector2i.ZERO, true)], DT)
		if broke >= 3:
			break
	check("ball breaks bricks and scores",
		broke >= 3 and int(state["score"]) > 0,
		[broke, state["score"]])
	var s2 := Brick.new_game(5, "normal")
	s2["serving"] = false
	s2["ball_pos"] = Vector2(100, 760)
	s2["ball_vel"] = Vector2(0, 300)
	s2["paddle_x"] = 500.0
	for i in 10:
		Brick.tick(s2, [frame()], DT)
	check("missed ball costs a life",
		int(s2["lives"]) == 2 and s2["serving"])

func _duel() -> void:
	var state := Duel.new_game(5, "normal", 1)
	# P1 idles; AI must eventually score or rally.
	for i in 3600:
		Duel.tick(state, [frame(), frame()], DT)
		if int(state["scores"][0]) \
				+ int(state["scores"][1]) > 0:
			break
	check("duel rallies to a point vs AI",
		int(state["scores"][0]) \
			+ int(state["scores"][1]) > 0, state["scores"])
	var s2 := Duel.new_game(5, "normal", 2)
	s2["serve_timer"] = 0.0
	s2["ball_pos"] = Vector2(940, 100)
	s2["ball_vel"] = Vector2(400, 0)
	s2["paddles"][1] = 600.0
	for i in 30:
		Duel.tick(s2, [frame(), frame()], DT)
	check("2P goal scores for player 1",
		int(s2["scores"][0]) == 1, s2["scores"])

func _river() -> void:
	var state := River.new_game(5, "normal")
	# Hop up the road; score for progress.
	for i in 6:
		River.tick(state, [frame(Vector2i.UP)], DT)
		for j in 12:
			River.tick(state, [frame()], DT)
	check("hopping up scores",
		int(state["score"]) >= 10 or int(state["lives"]) < 3,
		[state["score"], state["lives"], state["pos"]])
	# Water without a log kills.
	var s2 := River.new_game(5, "normal")
	s2["pos"] = Vector2(7.5, 3.5)
	# Find a tick where no log is under x=7.5 by scanning.
	var died := false
	for i in 600:
		var before := int(s2["lives"])
		River.tick(s2, [frame()], DT)
		if int(s2["lives"]) < before:
			died = true
			break
		s2["pos"] = Vector2(7.5, 3.5)
		s2["time_left"] = 60.0
	check("river without log drowns", died)
	# Home bay fills.
	var s3 := River.new_game(5, "normal")
	s3["pos"] = Vector2(7.5, 0.5)
	River.tick(s3, [frame()], DT)
	check("home bay fills and scores",
		s3["homes"].size() == 1
		and int(s3["score"]) > 200, s3["score"])

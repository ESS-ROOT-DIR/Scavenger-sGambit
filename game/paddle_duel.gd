extends RefCounted
## Paddle Duel: two-paddle ball duel, first-wave cartridge.
## 1P vs AI or 2P local/online (frames array). Pure sim.

const Grid := preload("res://game/arcade_grid.gd")

const BOARD := Vector2(960, 720)
const PADDLE_H := 110.0
const WIN_SCORE := 7

static func descriptor() -> Dictionary:
	return {"id": "paddle_duel", "title": "Paddle Duel",
		"input": "paddle", "orientation": "landscape",
		"board": [40, 30], "lives": 1, "ramp": 1.04,
		"score_unit": 1, "players": [1, 2], "coop": false}

static func new_game(seed_value: int, difficulty: String,
		players := 1) -> Dictionary:
	return {"seed": seed_value, "difficulty": difficulty,
		"tick": 0, "over": false, "score": 0, "level": 1,
		"lives": 1, "winner": 0, "players": clampi(players, 1, 2),
		"scores": [0, 0], "paddles": [360.0, 360.0],
		"ball_pos": BOARD * 0.5,
		"ball_vel": Vector2(340, 140), "serve_timer": 0.8}

static func _ai_axis(state: Dictionary) -> float:
	var dy: float = state["ball_pos"].y \
		- float(state["paddles"][1])
	# AI error grows with ball speed so rallies can end.
	var dead: float = 18.0 + state["ball_vel"].length() * 0.02
	if absf(dy) < dead:
		return 0.0
	return clampf(dy / 120.0, -1.0, 1.0)

static func tick(state: Dictionary, frames: Array,
		dt: float) -> Dictionary:
	var events: Array = []
	if state.get("over", false):
		return {"state": state, "events": events}
	state["tick"] = int(state["tick"]) + 1
	dt = clampf(dt, 0.0, 1.0 / 30.0)
	for i in 2:
		var move := 0.0
		if i == 1 and int(state["players"]) == 1:
			move = _ai_axis(state)
		elif i < frames.size():
			var frame: Dictionary = frames[i]
			var axis: Vector2 = frame.get("axis", Vector2.ZERO)
			var dir: Vector2i = frame.get("dir", Vector2i.ZERO)
			move = axis.y if absf(axis.y) > 0.05 \
				else float(dir.y)
		state["paddles"][i] = clampf(
			float(state["paddles"][i]) + move * 560.0 * dt,
			PADDLE_H * 0.5, BOARD.y - PADDLE_H * 0.5)
	if float(state["serve_timer"]) > 0.0:
		state["serve_timer"] = float(state["serve_timer"]) - dt
		return {"state": state, "events": events}
	var pos: Vector2 = state["ball_pos"]
	var vel: Vector2 = state["ball_vel"]
	# bounce_1d takes per-tick displacement, not px/sec.
	var by := Grid.bounce_1d(pos.y, vel.y * dt, 8.0,
		BOARD.y - 8.0)
	pos.y = by[0]
	if dt > 0.0:
		vel.y = by[1] / dt
	pos.x += vel.x * dt
	# Paddles at x=36 and x=BOARD.x-36.
	for i in 2:
		var px := 36.0 if i == 0 else BOARD.x - 36.0
		var toward := vel.x < 0.0 if i == 0 else vel.x > 0.0
		if toward and absf(pos.x - px) < 16.0 \
				and absf(pos.y
					- float(state["paddles"][i])) \
					<= PADDLE_H * 0.5 + 8.0:
			var offset := (pos.y
				- float(state["paddles"][i])) \
				/ (PADDLE_H * 0.5)
			var speed := minf(900.0, vel.length() * 1.04)
			var dirx := 1.0 if i == 0 else -1.0
			vel = Vector2(dirx * cos(offset * 1.1),
				sin(offset * 1.1)).normalized() * speed
			pos.x = px + dirx * 16.0
			events.append({"kind": "sound", "name": "paddle"})
	if pos.x < -20.0 or pos.x > BOARD.x + 20.0:
		var scorer := 1 if pos.x < 0.0 else 0
		state["scores"][scorer] = int(state["scores"][scorer]) + 1
		events.append({"kind": "score", "points": 1,
			"player": scorer})
		state["score"] = int(state["scores"][0])
		if int(state["scores"][scorer]) >= WIN_SCORE:
			state["over"] = true
			state["winner"] = scorer + 1
			events.append({"kind": "game_over",
				"outcome": "player%d_wins" % (scorer + 1)})
		else:
			state["ball_pos"] = BOARD * 0.5
			state["ball_vel"] = Vector2(
				340.0 if scorer == 0 else -340.0, 140)
			state["serve_timer"] = 0.8
			return {"state": state, "events": events}
	state["ball_pos"] = pos
	state["ball_vel"] = vel
	return {"state": state, "events": events}

static func presentation(state: Dictionary) -> Dictionary:
	var draw: Array = [
		{"kind": "rect", "pos": Vector2(28,
			float(state["paddles"][0]) - PADDLE_H * 0.5),
			"size": Vector2(14, PADDLE_H), "color": "player1"},
		{"kind": "rect", "pos": Vector2(BOARD.x - 42,
			float(state["paddles"][1]) - PADDLE_H * 0.5),
			"size": Vector2(14, PADDLE_H), "color": "player2"},
		{"kind": "circle", "pos": state["ball_pos"],
			"radius": 8.0, "color": "bubble"}]
	return {"draw": draw,
		"scores": [int(state["scores"][0]),
			int(state["scores"][1])],
		"level": 1, "over": bool(state.get("over", false))}


static func reset(state: Dictionary) -> Dictionary:
	return new_game(int(state.get("seed", 1)),
		str(state.get("difficulty", "normal")),
		int(state.get("players", 1)))

extends RefCounted
## Brick Paddle: paddle-and-bricks, first-wave cartridge.
## Pure deterministic sim on arcade_grid bounce primitives.

const Grid := preload("res://game/arcade_grid.gd")

const BOARD := Vector2(576, 768)  # 24x32 cells at 24px
const PADDLE_W := 96.0
const BALL_R := 8.0
const COLS := 10
const ROWS := 6

static func descriptor() -> Dictionary:
	return {"id": "brick_paddle", "title": "Brick Paddle",
		"input": "paddle", "orientation": "portrait",
		"board": [24, 32], "lives": 3, "ramp": 1.05,
		"score_unit": 10, "players": [1, 1]}

static func new_game(seed_value: int,
		difficulty: String) -> Dictionary:
	var bricks: Array = []
	for row in ROWS:
		for col in COLS:
			bricks.append({"rect": Rect2(28 + col * 52,
				80 + row * 28, 48, 22), "row": row,
				"alive": true})
	return {"seed": seed_value, "difficulty": difficulty,
		"tick": 0, "score": 0, "lives": 3, "level": 1,
		"over": false, "paddle_x": BOARD.x * 0.5,
		"ball_pos": Vector2(BOARD.x * 0.5, 640),
		"ball_vel": Vector2(150, -320), "serving": true,
		"bricks": bricks}

static func tick(state: Dictionary, frames: Array,
		dt: float) -> Dictionary:
	var events: Array = []
	if state.get("over", false):
		return {"state": state, "events": events}
	state["tick"] = int(state["tick"]) + 1
	dt = clampf(dt, 0.0, 1.0 / 30.0)
	var frame: Dictionary = frames[0] if frames.size() > 0 else {}
	var axis: Vector2 = frame.get("axis", Vector2.ZERO)
	var dir: Vector2i = frame.get("dir", Vector2i.ZERO)
	var move := axis.x if absf(axis.x) > 0.05 \
		else float(dir.x)
	state["vel_x"] = lerpf(float(state.get("vel_x", 0.0)),
		move * 520.0, clampf(dt * 20.0, 0.0, 1.0))
	state["paddle_x"] = clampf(float(state["paddle_x"]) \
		+ float(state["vel_x"]) * dt, PADDLE_W * 0.5,
		BOARD.x - PADDLE_W * 0.5)
	if state["serving"]:
		state["ball_pos"] = Vector2(state["paddle_x"], 640)
		if frame.get("a_pressed", false):
			state["serving"] = false
			events.append({"kind": "sound", "name": "serve"})
		return {"state": state, "events": events}
	var pos: Vector2 = state["ball_pos"]
	var vel: Vector2 = state["ball_vel"]
	# bounce_1d takes per-tick displacement, not px/sec:
	# passing vel.x teleported the ball ~150px/tick.
	var bx := Grid.bounce_1d(pos.x, vel.x * dt, BALL_R,
		BOARD.x - BALL_R)
	pos.x = bx[0]
	if dt > 0.0:
		vel.x = bx[1] / dt
	pos.y += vel.y * dt
	if pos.y < BALL_R:
		pos.y = BALL_R
		vel.y = absf(vel.y)
	# Paddle.
	if vel.y > 0.0 and pos.y + BALL_R >= 660.0 \
			and pos.y < 684.0 \
			and absf(pos.x - float(state["paddle_x"])) \
				<= PADDLE_W * 0.5 + BALL_R:
		var offset := (pos.x - float(state["paddle_x"])) \
			/ (PADDLE_W * 0.5)
		var speed := vel.length() * 1.01
		vel = Grid.paddle_bounce(offset) * speed
		pos.y = 660.0 - BALL_R
		events.append({"kind": "sound", "name": "paddle"})
	# Bricks.
	for brick in state["bricks"]:
		if not brick["alive"]:
			continue
		var rect: Rect2 = brick["rect"]
		if rect.grow(BALL_R).has_point(pos):
			brick["alive"] = false
			var points := 10 * (ROWS - int(brick["row"]))
			state["score"] = int(state["score"]) + points
			events.append({"kind": "score",
				"points": points})
			events.append({"kind": "sound", "name": "brick"})
			vel.y = -vel.y
			break
	if pos.y > BOARD.y + BALL_R:
		state["lives"] = int(state["lives"]) - 1
		events.append({"kind": "life_lost"})
		if int(state["lives"]) <= 0:
			state["over"] = true
			events.append({"kind": "game_over",
				"outcome": "game_over"})
		else:
			state["serving"] = true
			state["ball_vel"] = Vector2(150, -320)
	state["ball_pos"] = pos
	state["ball_vel"] = vel
	var alive := 0
	for brick in state["bricks"]:
		if brick["alive"]:
			alive += 1
	if alive == 0 and not state["over"]:
		events.append({"kind": "level_clear",
			"level": int(state["level"])})
		var fresh := new_game(int(state["seed"]),
			str(state["difficulty"]))
		fresh["score"] = state["score"]
		fresh["lives"] = state["lives"]
		fresh["level"] = int(state["level"]) + 1
		fresh["ball_vel"] = Vector2(150, -320) \
			* pow(1.05, float(state["level"]))
		return {"state": fresh, "events": events}
	return {"state": state, "events": events}

static func presentation(state: Dictionary) -> Dictionary:
	var draw: Array = []
	for brick in state["bricks"]:
		if brick["alive"]:
			draw.append({"kind": "rect",
				"pos": brick["rect"].position,
				"size": brick["rect"].size,
				"color": "brick%d" % int(brick["row"])})
	draw.append({"kind": "rect",
		"pos": Vector2(float(state["paddle_x"])
			- PADDLE_W * 0.5, 660),
		"size": Vector2(PADDLE_W, 14), "color": "player1"})
	draw.append({"kind": "circle", "pos": state["ball_pos"],
		"radius": BALL_R, "color": "bubble"})
	return {"draw": draw, "scores": [int(state["score"])],
		"level": int(state["level"]),
		"over": bool(state.get("over", false))}

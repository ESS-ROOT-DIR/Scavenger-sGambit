extends RefCounted
## River Crossing: lane crosser, first-wave cartridge.
## Hop the road, ride the logs, fill the home bays.
## Pure deterministic sim on arcade_grid lane velocities.

const Grid := preload("res://game/arcade_grid.gd")

const COLS := 15
const ROWS := 14
const CELL := 48.0
## Rows 1-5 river (logs), row 6 median, rows 7-11 road,
## row 12 start bank, row 0 home bays.
const HOME_BAYS := [1, 4, 7, 10, 13]

static func descriptor() -> Dictionary:
	return {"id": "river_crossing", "title": "River Crossing",
		"input": "dpad", "orientation": "portrait",
		"board": [15, 14], "lives": 3, "ramp": 1.10,
		"score_unit": 10, "players": [1, 1]}

static func new_game(seed_value: int,
		difficulty: String) -> Dictionary:
	return {"seed": seed_value, "difficulty": difficulty,
		"tick": 0, "score": 0, "lives": 3, "level": 1,
		"over": false, "pos": Vector2(7.5, 12.5),
		"homes": [], "time_left": 60.0, "hop_cooldown": 0.0}

static func _lane_speed(row: int, level: int) -> float:
	return Grid.lane_velocity(row, level, 1.6)

## Log spans on a river row at time t: [start, length] cells.
static func _phase(seed_value: int, row: int) -> float:
	return float(abs(hash([seed_value * 31, row])) % 1000) \
		/ 1000.0 * 6.0

static func _logs(row: int, level: int, t: float,
		seed_value := 0) -> Array:
	var speed := _lane_speed(row, level)
	var out: Array = []
	for i in 3:
		var start := fposmod(i * 6.0 + _phase(seed_value, row)
			+ t * speed,
			float(COLS + 6)) - 3.0
		out.append([start, 3.0 + float(row % 2)])
	return out

static func _cars(row: int, level: int, t: float,
		seed_value := 0) -> Array:
	var speed := _lane_speed(row, level) * 1.4
	var out: Array = []
	for i in 3:
		var start := fposmod(i * 7.0 + _phase(seed_value, row + 40)
			+ t * speed,
			float(COLS + 4)) - 2.0
		out.append([start, 2.0])
	return out

static func _die(state: Dictionary, events: Array,
		cause: String) -> void:
	state["lives"] = int(state["lives"]) - 1
	events.append({"kind": "life_lost", "cause": cause})
	events.append({"kind": "sound", "name": "splash"
		if cause == "water" else "thud"})
	if int(state["lives"]) <= 0:
		state["over"] = true
		events.append({"kind": "game_over",
			"outcome": "game_over"})
	else:
		state["pos"] = Vector2(7.5, 12.5)
		state["time_left"] = 60.0

static func tick(state: Dictionary, frames: Array,
		dt: float) -> Dictionary:
	var events: Array = []
	if state.get("over", false):
		return {"state": state, "events": events}
	state["tick"] = int(state["tick"]) + 1
	dt = clampf(dt, 0.0, 1.0 / 30.0)
	var t := float(state["tick"]) / 60.0
	state["time_left"] = float(state["time_left"]) - dt
	if float(state["time_left"]) <= 0.0:
		_die(state, events, "time")
		return {"state": state, "events": events}
	state["hop_cooldown"] = maxf(0.0,
		float(state["hop_cooldown"]) - dt)
	var frame: Dictionary = frames[0] if frames.size() > 0 else {}
	var dir: Vector2i = frame.get("dir", Vector2i.ZERO)
	if dir != Vector2i.ZERO \
			and float(state["hop_cooldown"]) <= 0.0:
		# One axis per hop, vertical wins ties.
		var hop := Vector2(0, dir.y) if dir.y != 0 \
			else Vector2(dir.x, 0)
		state["pos"] += hop
		state["pos"].x = clampf(state["pos"].x, 0.5,
			float(COLS) - 0.5)
		state["pos"].y = clampf(state["pos"].y, 0.5,
			float(ROWS) - 0.5)
		state["hop_cooldown"] = 0.16
		if hop.y < 0.0:
			state["score"] = int(state["score"]) + 10
			events.append({"kind": "score", "points": 10})
		events.append({"kind": "sound", "name": "hop"})
	var row := int(floor(state["pos"].y))
	# Home bays.
	if row == 0:
		var bay := -1
		for b in HOME_BAYS:
			if absf(state["pos"].x - (float(b) + 0.5)) < 1.0:
				bay = b
		if bay >= 0 and bay not in state["homes"]:
			state["homes"].append(bay)
			var points := 200 + int(state["time_left"]) * 2
			state["score"] = int(state["score"]) + points
			events.append({"kind": "score",
				"points": points})
			events.append({"kind": "sound", "name": "home"})
			if state["homes"].size() >= HOME_BAYS.size():
				events.append({"kind": "level_clear",
					"level": int(state["level"])})
				state["level"] = int(state["level"]) + 1
				state["homes"] = []
			state["pos"] = Vector2(7.5, 12.5)
			state["time_left"] = 60.0
		else:
			_die(state, events, "bank")
		return {"state": state, "events": events}
	# River: must stand on a log, and ride it.
	if row >= 1 and row <= 5:
		var on_log := false
		for log_span in _logs(row, int(state["level"]), t, int(state["seed"])):
			if state["pos"].x >= float(log_span[0]) \
					and state["pos"].x < float(log_span[0]) \
						+ float(log_span[1]):
				on_log = true
		if not on_log:
			_die(state, events, "water")
			return {"state": state, "events": events}
		state["pos"].x += _lane_speed(row,
			int(state["level"])) * dt
		if state["pos"].x < 0.0 \
				or state["pos"].x > float(COLS):
			_die(state, events, "water")
			return {"state": state, "events": events}
	# Road: cars kill.
	if row >= 7 and row <= 11:
		for car in _cars(row, int(state["level"]), t, int(state["seed"])):
			if state["pos"].x >= float(car[0]) \
					and state["pos"].x < float(car[0]) \
						+ float(car[1]):
				_die(state, events, "car")
				return {"state": state, "events": events}
	return {"state": state, "events": events}

static func presentation(state: Dictionary) -> Dictionary:
	var draw: Array = []
	var t := float(state["tick"]) / 60.0
	for row in ROWS:
		var color := "bank"
		if row >= 1 and row <= 5:
			color = "water"
		elif row >= 7 and row <= 11:
			color = "road"
		draw.append({"kind": "rect",
			"pos": Vector2(0, row * CELL),
			"size": Vector2(COLS * CELL, CELL),
			"color": color})
	for row in range(1, 6):
		for log_span in _logs(row, int(state["level"]), t, int(state["seed"])):
			draw.append({"kind": "rect",
				"pos": Vector2(float(log_span[0]) * CELL,
					row * CELL + 6),
				"size": Vector2(float(log_span[1]) * CELL,
					CELL - 12),
				"color": "log"})
	for row in range(7, 12):
		for car in _cars(row, int(state["level"]), t, int(state["seed"])):
			draw.append({"kind": "rect",
				"pos": Vector2(float(car[0]) * CELL,
					row * CELL + 8),
				"size": Vector2(float(car[1]) * CELL,
					CELL - 16),
				"color": "car"})
	for bay in HOME_BAYS:
		draw.append({"kind": "circle",
			"pos": Vector2((float(bay) + 0.5) * CELL,
				0.5 * CELL),
			"radius": 16.0,
			"color": "fruit" if bay in state["homes"]
				else "bubble"})
	draw.append({"kind": "circle",
		"pos": state["pos"] * CELL, "radius": 16.0,
		"color": "player1"})
	return {"draw": draw, "scores": [int(state["score"])],
		"level": int(state["level"]),
		"over": bool(state.get("over", false))}


static func reset(state: Dictionary) -> Dictionary:
	return new_game(int(state.get("seed", 1)),
		str(state.get("difficulty", "normal")))

static func lane_pattern(seed_value: int) -> Array:
	var out: Array = []
	for row in range(1, 6):
		out.append(_logs(row, 1, 0.0, seed_value))
	for row in range(7, 12):
		out.append(_cars(row, 1, 0.0, seed_value))
	return out

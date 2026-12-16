extends RefCounted
## Serpent Trail: grid trail-grower, first-wave cartridge.
## Pure deterministic sim, arcade_session contract.

const BOARD := Vector2i(24, 24)
const CELL := 24.0

static func descriptor() -> Dictionary:
	return {"id": "serpent_trail", "title": "Serpent Trail",
		"input": "dpad", "orientation": "square",
		"board": [24, 24], "lives": 1, "ramp": 1.05,
		"score_unit": 10, "players": [1, 1]}

static func new_game(seed_value: int,
		difficulty: String) -> Dictionary:
	var state := {"seed": seed_value, "difficulty": difficulty,
		"tick": 0, "score": 0, "over": false, "lives": 1,
		"level": 1,
		"snake": [Vector2i(8, 12), Vector2i(7, 12),
			Vector2i(6, 12)],
		"dir": Vector2i.RIGHT, "pending": Vector2i.RIGHT,
		"food": Vector2i(16, 12), "step_timer": 0.0,
		"rand_counter": 0}
	return state

static func _rand(state: Dictionary) -> float:
	var n := int(state["rand_counter"])
	state["rand_counter"] = n + 1
	return float(abs(hash([int(state["seed"]), n])) % 100000) \
		/ 100000.0

static func _place_food(state: Dictionary) -> void:
	for attempt in 200:
		var cell := Vector2i(
			int(_rand(state) * BOARD.x) % BOARD.x,
			int(_rand(state) * BOARD.y) % BOARD.y)
		if cell not in state["snake"]:
			state["food"] = cell
			return

static func tick(state: Dictionary, frames: Array,
		dt: float) -> Dictionary:
	var events: Array = []
	if state.get("over", false):
		return {"state": state, "events": events}
	state["tick"] = int(state["tick"]) + 1
	var frame: Dictionary = frames[0] if frames.size() > 0 else {}
	var want: Vector2i = frame.get("dir", Vector2i.ZERO)
	# No reversing into your own neck.
	if want != Vector2i.ZERO \
			and want != -Vector2i(state["dir"]) \
			and (want.x == 0 or want.y == 0):
		state["pending"] = want
	var interval := 0.16 / pow(1.05,
		float(state["snake"].size() / 5))
	state["step_timer"] = float(state["step_timer"]) + dt
	if float(state["step_timer"]) < interval:
		return {"state": state, "events": events}
	state["step_timer"] = 0.0
	state["dir"] = state["pending"]
	var head: Vector2i = state["snake"][0] + state["dir"]
	if head.x < 0 or head.y < 0 or head.x >= BOARD.x \
			or head.y >= BOARD.y or head in state["snake"]:
		state["over"] = true
		events.append({"kind": "game_over",
			"outcome": "game_over"})
		events.append({"kind": "life_lost"})
		return {"state": state, "events": events}
	state["snake"].push_front(head)
	if head == state["food"]:
		state["score"] = int(state["score"]) + 10
		events.append({"kind": "score", "points": 10})
		events.append({"kind": "sound", "name": "eat"})
		_place_food(state)
	else:
		state["snake"].pop_back()
	return {"state": state, "events": events}

static func presentation(state: Dictionary) -> Dictionary:
	var draw: Array = []
	draw.append({"kind": "circle",
		"pos": (Vector2(state["food"]) + Vector2(0.5, 0.5))
			* CELL,
		"radius": 9.0, "color": "fruit"})
	for i in state["snake"].size():
		draw.append({"kind": "rect",
			"pos": Vector2(state["snake"][i]) * CELL \
				+ Vector2(2, 2),
			"size": Vector2(CELL - 4, CELL - 4),
			"color": "player1" if i == 0 else "enemy"})
	return {"draw": draw, "scores": [int(state["score"])],
		"level": 1, "over": bool(state.get("over", false))}

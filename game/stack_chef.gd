extends RefCounted
## Stack Chef: BurgerTime archetype, original title/art.
## Walk ingredient segments to drop them level by level
## onto plates. Pepper stuns chasers. Pure sim.

const BOARD := Vector2(768, 624)
const ROWS_Y := [120.0, 216.0, 312.0, 408.0, 504.0]
const PLATE_Y := 576.0
const LADDERS_X := [96.0, 288.0, 480.0, 672.0]
const STACKS_X := [160.0, 352.0, 544.0]
const INGREDIENTS := ["bun_top", "lettuce", "patty",
	"cheese", "tomato", "bun_bottom"]

static func descriptor() -> Dictionary:
	return {"id": "stack_chef", "title": "Stack Chef",
		"input": "dpad_ab", "orientation": "landscape",
		"board": [32, 26], "lives": 3, "ramp": 1.08,
		"score_unit": 50, "players": [1, 1]}

static func new_game(seed_value: int,
		difficulty: String) -> Dictionary:
	var state := {"seed": seed_value,
		"difficulty": difficulty, "tick": 0, "score": 0,
		"lives": 3, "level": 1, "over": false,
		"chef": Vector2(384, ROWS_Y[4]), "pepper": 5,
		"invuln": 1.0, "rand_counter": 0,
		"ingredients": [], "enemies": [], "pepper_clouds": []}
	_load_level(state, 1)
	return state

static func _load_level(state: Dictionary, level: int) -> void:
	state["level"] = level
	state["ingredients"] = []
	# Each stack: ingredients on upper rows fall to plate.
	for sx in STACKS_X:
		for i in INGREDIENTS.size():
			var row := i % 4
			state["ingredients"].append({
				"kind": INGREDIENTS[i], "x": sx,
				"y": ROWS_Y[row] - 14.0, "row": row,
				"parts": [false, false, false, false],
				"falling": false, "done": false,
				"stack": sx})
	state["enemies"] = []
	var kinds := ["hotdog", "pickle", "egg", "hotdog"]
	for i in mini(2 + level, 4):
		state["enemies"].append({
			"kind": kinds[i],
			"pos": Vector2(80 + i * 200, ROWS_Y[i % 3]),
			"stun": 0.0, "wander": 0.0, "wander_dir": 0,
			"speed": 62.0
				* pow(1.08, float(level - 1))})
	state["chef"] = Vector2(384, ROWS_Y[4])
	state["invuln"] = 1.5
	state["pepper"] = maxi(int(state.get("pepper", 5)), 3)

static func _rand(state: Dictionary) -> float:
	var n := int(state["rand_counter"])
	state["rand_counter"] = n + 1
	return float(abs(hash([int(state["seed"]) * 13, n]))
		% 100000) / 100000.0

static func _nearest_row(y: float) -> int:
	var best := 0
	for i in ROWS_Y.size():
		if absf(y - ROWS_Y[i]) < absf(y - ROWS_Y[best]):
			best = i
	return best

static func tick(state: Dictionary, frames: Array,
		dt: float) -> Dictionary:
	var events: Array = []
	if state.get("over", false):
		return {"state": state, "events": events}
	state["tick"] = int(state["tick"]) + 1
	dt = clampf(dt, 0.0, 1.0 / 30.0)
	var frame: Dictionary = frames[0] if frames.size() > 0 else {}
	var dir: Vector2i = frame.get("dir", Vector2i.ZERO)
	var chef: Vector2 = state["chef"]
	var row := _nearest_row(chef.y)
	var on_row := absf(chef.y - ROWS_Y[row]) < 4.0
	var near_ladder := -1.0
	for lx in LADDERS_X:
		if absf(chef.x - lx) < 18.0:
			near_ladder = lx
	if dir.y != 0 and near_ladder > 0.0:
		chef.x = near_ladder
		chef.y = clampf(chef.y + dir.y * 150.0 * dt,
			ROWS_Y[0], ROWS_Y[4])
	elif on_row:
		chef.y = ROWS_Y[row]
		chef.x = clampf(chef.x + dir.x * 190.0 * dt,
			36.0, BOARD.x - 36.0)
	state["chef"] = chef
	state["invuln"] = maxf(0.0, float(state["invuln"]) - dt)
	if frame.get("a_pressed", false) \
			and int(state["pepper"]) > 0:
		state["pepper"] = int(state["pepper"]) - 1
		state["pepper_clouds"].append({
			"pos": chef + Vector2(dir.x * 36, -10),
			"life": 0.7})
		events.append({"kind": "sound", "name": "pepper"})
	var clouds: Array = []
	for cloud in state["pepper_clouds"]:
		cloud["life"] = float(cloud["life"]) - dt
		if float(cloud["life"]) > 0.0:
			clouds.append(cloud)
			for e in state["enemies"]:
				if Vector2(cloud["pos"]) \
						.distance_to(e["pos"]) < 52.0:
					e["stun"] = 3.0
	state["pepper_clouds"] = clouds
	# Walk segments: press parts under chef feet.
	for ing in state["ingredients"]:
		if ing["done"] or ing["falling"]:
			continue
		if int(ing["row"]) == row \
				or absf(chef.y - (float(ing["y"]) + 14.0)) < 6.0:
			for part in 4:
				var px: float = ing["x"] - 54.0 + part * 36.0
				if absf(chef.x - px) < 20.0:
					ing["parts"][part] = true
			if not false in ing["parts"]:
				ing["falling"] = true
				events.append({"kind": "sound",
					"name": "drop"})
	# Falling ingredients land one row down or plate,
	# chain-press ingredient below, crush enemies.
	for ing in state["ingredients"]:
		if not ing["falling"]:
			continue
		ing["y"] = float(ing["y"]) + 260.0 * dt
		var target_y := PLATE_Y - 14.0
		var target_row := 99
		for other in state["ingredients"]:
			if other == ing or other["done"]:
				continue
			if absf(float(other["x"]) - float(ing["x"])) < 8.0 \
					and float(other["y"]) > float(ing["y"]) \
					and float(other["y"]) - 22.0 < target_y:
				target_y = float(other["y"]) - 22.0
				target_row = int(other["row"])
		if float(ing["y"]) >= target_y:
			ing["y"] = target_y
			ing["falling"] = false
			ing["parts"] = [false, false, false, false]
			if target_y >= PLATE_Y - 40.0:
				ing["done"] = true
				state["score"] = int(state["score"]) + 200
				events.append({"kind": "score",
					"points": 200,
					"pos": Vector2(ing["x"], ing["y"])})
			else:
				ing["row"] = target_row
				state["score"] = int(state["score"]) + 50
				events.append({"kind": "score",
					"points": 50,
					"pos": Vector2(ing["x"], ing["y"])})
				# Chain: ingredient below fully pressed.
				for other in state["ingredients"]:
					if other != ing and not other["done"] \
							and absf(float(other["x"])
								- float(ing["x"])) < 8.0 \
							and absf(float(other["y"])
								- (target_y + 22.0)) < 8.0:
						other["falling"] = true
			for e in state["enemies"]:
				if absf(e["pos"].x - float(ing["x"])) < 62.0 \
						and absf(e["pos"].y
							- (float(ing["y"]) + 14.0)) < 30.0:
					e["stun"] = 5.0
					e["pos"] = Vector2(
						60 + _rand(state) * 640, ROWS_Y[0])
					state["score"] = int(state["score"]) + 300
					events.append({"kind": "score",
						"points": 300, "pos": e["pos"]})
	# Enemies chase along rows and ladders.
	for e in state["enemies"]:
		if float(e["stun"]) > 0.0:
			e["stun"] = float(e["stun"]) - dt
			continue
		var pos: Vector2 = e["pos"]
		var erow := _nearest_row(pos.y)
		if absf(pos.y - ROWS_Y[erow]) > 4.0:
			pos.y = move_toward(pos.y,
				ROWS_Y[_nearest_row(chef.y)],
				float(e["speed"]) * dt)
		elif erow != row:
			var lx: float = LADDERS_X[0]
			for cand in LADDERS_X:
				if absf(cand - pos.x) < absf(lx - pos.x):
					lx = cand
			if absf(pos.x - lx) > 6.0:
				pos.x = move_toward(pos.x, lx,
					float(e["speed"]) * dt)
			else:
				pos.x = lx
				pos.y += signf(chef.y - pos.y) \
					* float(e["speed"]) * dt
		else:
			# Random chance: sometimes wander off instead
			# of beelining, so chef is not corner-locked.
			e["wander"] = float(e.get("wander", 0.0)) - dt
			if float(e["wander"]) <= 0.0:
				e["wander"] = 1.2 + _rand(state) * 2.0
				e["wander_dir"] = [-1, 0, 0, 1][
					int(_rand(state) * 4.0) % 4] \
					if _rand(state) < 0.35 else 0
			if int(e.get("wander_dir", 0)) != 0:
				pos.x = clampf(pos.x
					+ int(e["wander_dir"])
					* float(e["speed"]) * 0.8 * dt,
					36.0, BOARD.x - 36.0)
			else:
				pos.x = move_toward(pos.x, chef.x,
					float(e["speed"]) * dt)
		e["pos"] = pos
		if float(state["invuln"]) <= 0.0 \
				and pos.distance_to(chef) < 30.0:
			state["lives"] = int(state["lives"]) - 1
			state["invuln"] = 2.0
			state["chef"] = Vector2(384, ROWS_Y[4])
			events.append({"kind": "life_lost"})
			if int(state["lives"]) <= 0:
				state["over"] = true
				events.append({"kind": "game_over",
					"outcome": "game_over"})
	var done := 0
	for ing in state["ingredients"]:
		if ing["done"]:
			done += 1
	if done == state["ingredients"].size() \
			and not state["over"]:
		events.append({"kind": "level_clear",
			"level": int(state["level"])})
		_load_level(state, int(state["level"]) + 1)
	return {"state": state, "events": events}

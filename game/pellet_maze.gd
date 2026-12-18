extends RefCounted
## Pellet Maze: maze-chase archetype, original maze/art.
## Eat pellets, power pellets turn ghosts edible, fruit
## bonus, tunnel wrap, levels ramp. Pure deterministic sim.

const COLS := 19
const ROWS := 21
const CELL := 36
const BOARD := Vector2(COLS * CELL, ROWS * CELL)
const MAZE := [
	"###################",
	"#........#........#",
	"#.##.###.#.###.##.#",
	"#o##.###.#.###.##o#",
	"#.................#",
	"#.##.#.#####.#.##.#",
	"#....#...#...#....#",
	"####.### # ###.####",
	"   #.#       #.#   ",
	"####.# ##-## #.####",
	"    .  #GGG#  .    ",
	"####.# ##### #.####",
	"   #.#       #.#   ",
	"####.# ##### #.####",
	"#........#........#",
	"#.##.###.#.###.##.#",
	"#o.#.....P.....#.o#",
	"##.#.#.#####.#.#.##",
	"#....#...#...#....#",
	"#.######.#.######.#",
	"#.................#",
	]
const DIRS := [Vector2i(1, 0), Vector2i(-1, 0),
	Vector2i(0, 1), Vector2i(0, -1)]

static func descriptor() -> Dictionary:
	return {"id": "pellet_maze", "title": "Pellet Maze",
		"input": "dpad", "orientation": "portrait",
		"board": [19, 21], "lives": 3, "ramp": 1.06,
		"score_unit": 10, "players": [1, 1]}

static func _wall(x: int, y: int) -> bool:
	if y < 0 or y >= ROWS:
		return true
	if x < 0 or x >= COLS:
		return y != 10
	return MAZE[y][x] == "#" or MAZE[y][x] == "-"

static func new_game(seed_value: int,
		difficulty: String) -> Dictionary:
	var state := {"seed": seed_value,
		"difficulty": difficulty, "tick": 0, "score": 0,
		"lives": 3, "level": 1, "over": false,
		"rand_counter": 0, "frightened": 0.0,
		"ghost_chain": 0, "fruit": Vector2i(-1, -1),
		"fruit_left": 0.0, "pellets": {}}
	_load_level(state, 1)
	return state

static func _load_level(state: Dictionary, level: int) -> void:
	state["level"] = level
	state["pellets"] = {}
	for y in ROWS:
		for x in COLS:
			var c: String = MAZE[y][x]
			if c == "." or c == "o":
				state["pellets"]["%d,%d" % [x, y]] = c
	state["player"] = Vector2(9.5, 16.5)
	state["dir"] = Vector2i(-1, 0)
	state["want_dir"] = Vector2i(-1, 0)
	state["ghosts"] = []
	var starts := [Vector2(8.5, 10.5), Vector2(9.5, 10.5),
		Vector2(10.5, 10.5), Vector2(9.5, 8.5)]
	for i in 4:
		state["ghosts"].append({"pos": starts[i],
			"dir": DIRS[i % 2], "mode": "chase",
			"release": float(i) * 2.0, "index": i})
	state["frightened"] = 0.0
	state["fruit"] = Vector2i(-1, -1)
	state["eaten"] = 0

static func _rand(state: Dictionary) -> float:
	var n := int(state["rand_counter"])
	state["rand_counter"] = n + 1
	return float(abs(hash([int(state["seed"]) * 7, n]))
		% 100000) / 100000.0

static func _can_move(pos: Vector2, dir: Vector2i) -> bool:
	var cell := Vector2i(floori(pos.x), floori(pos.y))
	var center := Vector2(cell) + Vector2(0.5, 0.5)
	if pos.distance_to(center) > 0.12:
		return dir == Vector2i(signi(int(round(
			center.x - pos.x))), signi(int(round(
			center.y - pos.y)))) or true
	return not _wall(cell.x + dir.x, cell.y + dir.y)

static func _move_actor(pos: Vector2, dir: Vector2i,
		speed: float, dt: float) -> Vector2:
	var cell := Vector2i(floori(pos.x), floori(pos.y))
	var center := Vector2(cell) + Vector2(0.5, 0.5)
	if _wall(cell.x + dir.x, cell.y + dir.y):
		# Stop at cell center facing wall.
		if (dir.x > 0 and pos.x >= center.x) \
				or (dir.x < 0 and pos.x <= center.x) \
				or (dir.y > 0 and pos.y >= center.y) \
				or (dir.y < 0 and pos.y <= center.y):
			return center
	pos += Vector2(dir) * speed * dt
	if pos.x < -0.5:
		pos.x = COLS + 0.5
	elif pos.x > COLS + 0.5:
		pos.x = -0.5
	return pos

static func tick(state: Dictionary, frames: Array,
		dt: float) -> Dictionary:
	var events: Array = []
	if state.get("over", false):
		return {"state": state, "events": events}
	state["tick"] = int(state["tick"]) + 1
	dt = clampf(dt, 0.0, 1.0 / 30.0)
	var frame: Dictionary = frames[0] if frames.size() > 0 else {}
	var want: Vector2i = frame.get("dir", Vector2i.ZERO)
	if want != Vector2i.ZERO:
		if want.x != 0:
			want.y = 0
		state["want_dir"] = want
	var speed := 6.2 * pow(1.04, float(state["level"]) - 1.0)
	var pos: Vector2 = state["player"]
	var cell := Vector2i(floori(pos.x), floori(pos.y))
	var center := Vector2(cell) + Vector2(0.5, 0.5)
	if state["want_dir"] != state["dir"] \
			and pos.distance_to(center) < speed * dt + 0.02:
		if not _wall(cell.x + state["want_dir"].x,
				cell.y + state["want_dir"].y):
			pos = center
			state["dir"] = state["want_dir"]
	pos = _move_actor(pos, state["dir"], speed, dt)
	state["player"] = pos
	cell = Vector2i(floori(pos.x), floori(pos.y))
	var key := "%d,%d" % [cell.x, cell.y]
	if state["pellets"].has(key):
		var kind: String = state["pellets"][key]
		state["pellets"].erase(key)
		state["eaten"] = int(state["eaten"]) + 1
		if kind == "o":
			state["score"] = int(state["score"]) + 50
			state["frightened"] = maxf(2.5,
				7.0 - float(state["level"]) * 0.5)
			state["ghost_chain"] = 0
			events.append({"kind": "powerup",
				"powerup": "power"})
		else:
			state["score"] = int(state["score"]) + 10
			events.append({"kind": "sound", "name": "pop"})
		if int(state["eaten"]) == 70:
			state["fruit"] = Vector2i(9, 13)
			state["fruit_left"] = 9.0
	if state["fruit"].x >= 0:
		state["fruit_left"] = float(state["fruit_left"]) - dt
		if cell == state["fruit"]:
			state["score"] = int(state["score"]) + 300
			state["fruit"] = Vector2i(-1, -1)
			events.append({"kind": "score", "points": 300,
				"pos": pos * CELL})
		elif float(state["fruit_left"]) <= 0.0:
			state["fruit"] = Vector2i(-1, -1)
	state["frightened"] = maxf(0.0,
		float(state["frightened"]) - dt)
	# Ghosts: chase player, scatter corners in waves,
	# frightened flee random, eaten return home.
	var scatter := int(state["tick"] / 60) % 27 >= 20
	var corners := [Vector2(17, 1), Vector2(1, 1),
		Vector2(17, 19), Vector2(1, 19)]
	for g in state["ghosts"]:
		if float(g["release"]) > 0.0:
			g["release"] = float(g["release"]) - dt
			continue
		var gpos: Vector2 = g["pos"]
		var gcell := Vector2i(floori(gpos.x), floori(gpos.y))
		var gcenter := Vector2(gcell) + Vector2(0.5, 0.5)
		if gpos.distance_to(gcenter) < speed * dt * 0.6:
			gpos = gcenter
			var options: Array = []
			for d in DIRS:
				if d == -g["dir"]:
					continue
				if not _wall(gcell.x + d.x, gcell.y + d.y):
					options.append(d)
			if options.is_empty():
				options = [-g["dir"]]
			var target: Vector2 = pos
			if g["mode"] == "eyes":
				target = Vector2(9.5, 10.5)
			elif scatter:
				target = corners[int(g["index"])]
			elif int(g["index"]) == 1:
				target = pos + Vector2(state["dir"]) * 3.0
			if float(state["frightened"]) > 0.0 \
					and g["mode"] != "eyes":
				g["dir"] = options[int(_rand(state)
					* options.size()) % options.size()]
			else:
				var best: Vector2i = options[0]
				var best_d := 1e9
				for d in options:
					var dd := (Vector2(gcell + d)
						+ Vector2(0.5, 0.5)).distance_to(target)
					if dd < best_d:
						best_d = dd
						best = d
				g["dir"] = best
		var gspeed := speed * (0.55 if float(
			state["frightened"]) > 0.0
			and g["mode"] != "eyes" else 0.92)
		if g["mode"] == "eyes":
			gspeed = speed * 1.6
		g["pos"] = _move_actor(gpos, g["dir"], gspeed, dt)
		if g["mode"] == "eyes" and Vector2(g["pos"]) \
				.distance_to(Vector2(9.5, 10.5)) < 0.6:
			g["mode"] = "chase"
		if Vector2(g["pos"]).distance_to(pos) < 0.65:
			if float(state["frightened"]) > 0.0 \
					and g["mode"] != "eyes":
				state["ghost_chain"] = int(
					state["ghost_chain"]) + 1
				var points := 200 * int(pow(2,
					int(state["ghost_chain"]) - 1))
				state["score"] = int(state["score"]) + points
				g["mode"] = "eyes"
				events.append({"kind": "score",
					"points": points, "pos": pos * CELL})
			elif g["mode"] != "eyes":
				state["lives"] = int(state["lives"]) - 1
				events.append({"kind": "life_lost"})
				if int(state["lives"]) <= 0:
					state["over"] = true
					events.append({"kind": "game_over",
						"outcome": "game_over"})
				else:
					state["player"] = Vector2(9.5, 16.5)
					state["dir"] = Vector2i(-1, 0)
					state["want_dir"] = Vector2i(-1, 0)
					for gg in state["ghosts"]:
						gg["release"] = 1.0
	if state["pellets"].is_empty() and not state["over"]:
		events.append({"kind": "level_clear",
			"level": int(state["level"])})
		var keep_score: int = state["score"]
		var keep_lives: int = state["lives"]
		_load_level(state, int(state["level"]) + 1)
		state["score"] = keep_score
		state["lives"] = keep_lives
	return {"state": state, "events": events}

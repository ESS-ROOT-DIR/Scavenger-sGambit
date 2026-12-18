extends RefCounted
## Formation Strike: Galaga archetype, original title/art.
## Pure deterministic sim. Formation sways and descends,
## divers swoop at the ship, enemy fire, levels ramp.

const BOARD := Vector2(576, 768)
const SHIP_Y := 690.0
const COLS := 8
const ROWS := 5

static func descriptor() -> Dictionary:
	return {"id": "formation_strike",
		"title": "Formation Strike", "input": "dpad_ab",
		"orientation": "portrait", "board": [24, 32],
		"lives": 3, "ramp": 1.08, "score_unit": 50,
		"players": [1, 1]}

static func new_game(seed_value: int,
		difficulty: String) -> Dictionary:
	var state := {"seed": seed_value,
		"difficulty": difficulty, "tick": 0, "score": 0,
		"lives": 3, "level": 1, "over": false,
		"ship_x": BOARD.x * 0.5, "cooldown": 0.0,
		"invuln": 1.0, "sway": 0.0, "rand_counter": 0,
		"bullets": [], "enemy_bullets": [], "enemies": [],
		"dual": false, "weapon": 1, "powerups": [],
		"shield": false, "fire_level": 1,
		"captive": false, "beam_left": 0.0}
	_load_level(state, 1)
	return state

static func _load_level(state: Dictionary, level: int) -> void:
	state["level"] = level
	state["enemies"] = []
	state["bullets"] = []
	state["enemy_bullets"] = []
	for row in ROWS:
		for col in COLS:
			state["enemies"].append({
				"home": Vector2(88 + col * 57, 90 + row * 48),
				"pos": Vector2(88 + col * 57, 90 + row * 48),
				"row": row, "alive": true,
				"mode": "formation", "t": 0.0,
				"from": Vector2.ZERO})
	state["ship_x"] = BOARD.x * 0.5
	state["invuln"] = 1.5

static func _rand(state: Dictionary) -> float:
	var n := int(state["rand_counter"])
	state["rand_counter"] = n + 1
	return float(abs(hash([int(state["seed"]), n])) % 100000) \
		/ 100000.0

static func tick(state: Dictionary, frames: Array,
		dt: float) -> Dictionary:
	var events: Array = []
	if state.get("over", false):
		return {"state": state, "events": events}
	state["tick"] = int(state["tick"]) + 1
	dt = clampf(dt, 0.0, 1.0 / 30.0)
	var frame: Dictionary = frames[0] if frames.size() > 0 else {}
	var dir: Vector2i = frame.get("dir", Vector2i.ZERO)
	var axis: Vector2 = frame.get("axis", Vector2.ZERO)
	var move := axis.x if absf(axis.x) > 0.05 else float(dir.x)
	state["vel_x"] = lerpf(float(state.get("vel_x", 0.0)),
		move * 380.0, clampf(dt * 18.0, 0.0, 1.0))
	state["ship_x"] = clampf(float(state["ship_x"])
		+ float(state["vel_x"]) * dt, 28.0, BOARD.x - 28.0)
	state["cooldown"] = maxf(0.0,
		float(state["cooldown"]) - dt)
	state["invuln"] = maxf(0.0, float(state["invuln"]) - dt)
	if (frame.get("a", false) or frame.get("a_pressed", false)) \
			and float(state["cooldown"]) <= 0.0:
		state["cooldown"] = [0.22, 0.17, 0.13][clampi(int(state.get("fire_level", 1)) - 1, 0, 2)]
		var offsets := [0.0]
		if state["dual"]:
			offsets = [-26.0, 26.0]
		for off in offsets:
			state["bullets"].append({
				"pos": Vector2(state["ship_x"] + off,
					SHIP_Y - 24),
				"vel": Vector2(0, -560)})
			if int(state["weapon"]) >= 2:
				state["bullets"].append({
					"pos": Vector2(state["ship_x"] + off,
						SHIP_Y - 24),
					"vel": Vector2(-110, -540)})
				state["bullets"].append({
					"pos": Vector2(state["ship_x"] + off,
						SHIP_Y - 24),
					"vel": Vector2(110, -540)})
			if int(state["weapon"]) >= 3:
				state["bullets"].append({
					"pos": Vector2(state["ship_x"] + off,
						SHIP_Y - 24),
					"vel": Vector2(0, -700)})
		events.append({"kind": "sound", "name": "shoot"})
	state["sway"] = float(state["sway"]) + dt
	var sway_x := sin(float(state["sway"]) * 0.55) * 30.0
	var descend := float(state["sway"]) * 2.2 \
		* pow(1.08, float(state["level"]) - 1.0)
	var alive := 0
	for e in state["enemies"]:
		if not e["alive"]:
			continue
		alive += 1
		if e["mode"] == "formation":
			e["pos"] = Vector2(e["home"].x + sway_x,
				e["home"].y + descend)
			if int(e["row"]) == 0 and not state["captive"] \
					and not state["dual"] \
					and _rand(state) < dt * 0.010:
				e["mode"] = "beam"
				e["t"] = 0.0
				e["from"] = e["pos"]
				e["beam_x"] = float(state["ship_x"])
				e["captor"] = true
			elif _rand(state) < dt * 0.005 \
					* float(state["level"]):
				e["mode"] = "dive"
				e["t"] = 0.0
				e["from"] = e["pos"]
				e["target_x"] = float(state["ship_x"])
			elif _rand(state) < dt * 0.016 \
					* (0.7 + 0.3 * float(state["level"])):
				state["enemy_bullets"].append({
					"pos": e["pos"] + Vector2(0, 16),
					"vel": Vector2(0, 175 + 15 * int(state["level"]))})
		elif e["mode"] == "beam":
			e["t"] = float(e["t"]) + dt
			var bt := float(e["t"])
			if not e.has("beam_x"):
				e["beam_x"] = float(state["ship_x"])
			var hover := Vector2(float(e["beam_x"]), 300)
			if bt < 1.2:
				e["pos"] = Vector2(e["from"]).lerp(
					hover, bt / 1.2)
			elif bt < 3.4:
				e["pos"] = hover
				state["beam_left"] = 3.4 - bt
				if absf(float(state["ship_x"])
						- hover.x) < 46.0 \
						and float(state["invuln"]) <= 0.0:
					# Tractor capture: lose ship, captor
					# carries it back to formation.
					state["captive"] = true
					e["mode"] = "formation"
					e["carrying"] = true
					events.append({"kind": "captured"})
					_hit_ship(state, events)
			else:
				e["mode"] = "formation"
				state["beam_left"] = 0.0
		else:
			e["t"] = float(e["t"]) + dt
			var t := float(e["t"]) / maxf(1.9, 3.4 - 0.18 * float(state["level"]))
			if t >= 1.0:
				e["mode"] = "formation"
			else:
				if not e.has("target_x"):
					e["target_x"] = float(state["ship_x"])
				var target := Vector2(
					float(e["target_x"]), SHIP_Y)
				var swoop := sin(t * PI)
				e["pos"] = Vector2(e["from"]).lerp(
					target, t * t) + Vector2(
					sin(t * TAU * 1.5) * 70.0 * swoop, 0)
		if float(state["invuln"]) <= 0.0 \
				and Vector2(e["pos"]).distance_to(
					Vector2(state["ship_x"], SHIP_Y)) < 30.0:
			_hit_ship(state, events)
	var bullets: Array = []
	for b in state["bullets"]:
		b["pos"] += b["vel"] * dt
		var dead: bool = b["pos"].y < -10.0
		if not dead:
			for e in state["enemies"]:
				if e["alive"] and Vector2(b["pos"]) \
						.distance_to(e["pos"]) < 24.0:
					e["alive"] = false
					var points := 50 * (ROWS - int(e["row"])) \
						* (2 if e["mode"] == "dive" else 1)
					state["score"] = int(state["score"]) + points
					events.append({"kind": "score",
						"points": points,
						"pos": e["pos"]})
					events.append({"kind": "sound",
						"name": "explode"})
					if e.get("carrying", false) \
							and state["captive"]:
						state["captive"] = false
						state["dual"] = true
						events.append({"kind": "rescued"})
					elif _rand(state) < 0.03:
						var roll := _rand(state)
						var kind := "W" if roll < 0.4 \
							else "F" if roll < 0.7 \
							else "S" if roll < 0.9 else "+"
						state["powerups"].append({
							"kind": kind, "pos": e["pos"],
							"vel": Vector2(0, 130)})
					dead = true
					break
		if not dead:
			bullets.append(b)
	state["bullets"] = bullets
	var ebullets: Array = []
	for b in state["enemy_bullets"]:
		b["pos"] += b["vel"] * dt
		if b["pos"].y > BOARD.y + 10.0:
			continue
		if float(state["invuln"]) <= 0.0 \
				and Vector2(b["pos"]).distance_to(
					Vector2(state["ship_x"], SHIP_Y)) < 22.0:
			_hit_ship(state, events)
			continue
		ebullets.append(b)
	state["enemy_bullets"] = ebullets
	var powerups: Array = []
	for pu in state["powerups"]:
		pu["pos"] += pu["vel"] * dt
		if pu["pos"].y > BOARD.y + 10.0:
			continue
		if Vector2(pu["pos"]).distance_to(
				Vector2(state["ship_x"], SHIP_Y)) < 34.0:
			var pkind := str(pu.get("kind", "W"))
			match pkind:
				"W":
					if int(state["weapon"]) < 3:
						state["weapon"] = int(state["weapon"]) + 1
					else:
						state["score"] = int(state["score"]) + 250
				"F":
					if int(state.get("fire_level", 1)) < 3:
						state["fire_level"] = int(state["fire_level"]) + 1
					else:
						state["score"] = int(state["score"]) + 250
				"S":
					state["shield"] = true
				"+":
					state["lives"] = mini(5, int(state["lives"]) + 1)
			events.append({"kind": "powerup",
				"powerup": pkind,
				"weapon": int(state["weapon"])})
			continue
		powerups.append(pu)
	state["powerups"] = powerups
	alive = 0
	for e in state["enemies"]:
		if e["alive"]:
			alive += 1
	if alive == 0 and not state["over"]:
		events.append({"kind": "level_clear",
			"level": int(state["level"])})
		_load_level(state, int(state["level"]) + 1)
		state["sway"] = 0.0
	return {"state": state, "events": events}

static func _hit_ship(state: Dictionary, events: Array) -> void:
	if state.get("shield", false) and not state.get("captive", false):
		state["shield"] = false
		state["invuln"] = 2.0
		state["enemy_bullets"] = []
		events.append({"kind": "sound", "name": "pop"})
		return
	state["lives"] = int(state["lives"]) - 1
	state["fire_level"] = 1
	state["invuln"] = 2.0
	state["enemy_bullets"] = []
	state["dual"] = false
	state["weapon"] = 1
	events.append({"kind": "life_lost"})
	events.append({"kind": "sound", "name": "ship_down"})
	if int(state["lives"]) <= 0:
		state["over"] = true
		events.append({"kind": "game_over",
			"outcome": "game_over"})

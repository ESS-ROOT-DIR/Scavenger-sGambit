extends RefCounted
## Rockfall Blaster: Astro Smash archetype, original
## title/art. Rocks and spinners fall, shoot them before
## they land or hit the ship. Pure deterministic sim.

const BOARD := Vector2(576, 768)
const SHIP_Y := 690.0

static func descriptor() -> Dictionary:
	return {"id": "rockfall_blaster",
		"title": "Rockfall Blaster", "input": "dpad_ab",
		"orientation": "portrait", "board": [24, 32],
		"lives": 3, "ramp": 1.08, "score_unit": 10,
		"players": [1, 1]}

static func new_game(seed_value: int,
		difficulty: String) -> Dictionary:
	return {"seed": seed_value, "difficulty": difficulty,
		"tick": 0, "score": 0, "lives": 3, "level": 1,
		"over": false, "ship_x": BOARD.x * 0.5,
		"cooldown": 0.0, "invuln": 1.0, "spawn_left": 0.4,
		"kills": 0, "rand_counter": 0,
		"bullets": [], "rocks": [], "weapon": 1,
		"dual": false, "powerups": [], "next_life_at": 1000}

static func _rand(state: Dictionary) -> float:
	var n := int(state["rand_counter"])
	state["rand_counter"] = n + 1
	return float(abs(hash([int(state["seed"]) * 7, n]))
		% 100000) / 100000.0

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
		move * 420.0, clampf(dt * 18.0, 0.0, 1.0))
	state["ship_x"] = clampf(float(state["ship_x"])
		+ float(state["vel_x"]) * dt, 28.0, BOARD.x - 28.0)
	state["cooldown"] = maxf(0.0,
		float(state["cooldown"]) - dt)
	state["invuln"] = maxf(0.0, float(state["invuln"]) - dt)
	if (frame.get("a", false) or frame.get("a_pressed", false)) \
			and float(state["cooldown"]) <= 0.0:
		state["cooldown"] = 0.18
		var offsets := [0.0]
		if state["dual"]:
			offsets = [-26.0, 26.0]
		for off in offsets:
			state["bullets"].append({
				"pos": Vector2(state["ship_x"] + off,
					SHIP_Y - 24),
				"vel": Vector2(0, -620)})
			if int(state["weapon"]) >= 2:
				state["bullets"].append({
					"pos": Vector2(state["ship_x"] + off,
						SHIP_Y - 24),
					"vel": Vector2(-120, -600)})
				state["bullets"].append({
					"pos": Vector2(state["ship_x"] + off,
						SHIP_Y - 24),
					"vel": Vector2(120, -600)})
			if int(state["weapon"]) >= 3:
				state["bullets"].append({
					"pos": Vector2(state["ship_x"] + off,
						SHIP_Y - 24),
					"vel": Vector2(0, -780)})
		events.append({"kind": "sound", "name": "shoot"})
	state["spawn_left"] = float(state["spawn_left"]) - dt
	if float(state["spawn_left"]) <= 0.0:
		var ramp := pow(1.08, float(state["level"]) - 1.0)
		state["spawn_left"] = maxf(0.32, 0.85 / ramp) \
			* (0.7 + _rand(state) * 0.6)
		var roll := _rand(state)
		var spinner := roll < 0.22
		var missile := roll >= 0.22 and roll < 0.36 \
			and int(state["level"]) >= 1
		state["rocks"].append({
			"pos": Vector2(36 + _rand(state) * (BOARD.x - 72),
				-30),
			"vel": Vector2((_rand(state) - 0.5) * 90.0,
				(105 + _rand(state) * 85) * ramp),
			"radius": 15.0 if spinner else
				20.0 + _rand(state) * 16.0,
			"spin": (_rand(state) - 0.5) * 3.0,
			"angle": _rand(state) * TAU,
			"kind": "missile" if missile else
				("spinner" if spinner else "rock"),
			"hp": 2 if spinner else 1})
	var bullets: Array = []
	for b in state["bullets"]:
		b["pos"] += b["vel"] * dt
		var dead: bool = b["pos"].y < -10.0
		if not dead:
			for rock in state["rocks"]:
				if rock["hp"] > 0 and Vector2(b["pos"]) \
						.distance_to(rock["pos"]) \
						< float(rock["radius"]) + 5.0:
					rock["hp"] = int(rock["hp"]) - 1
					dead = true
					if int(rock["hp"]) <= 0:
						var points := 50 if \
							rock["kind"] in ["spinner",
								"missile"] else 10
						state["score"] = int(state["score"]) \
							+ points
						state["kills"] = int(state["kills"]) + 1
						if int(state["score"]) \
								>= int(state["next_life_at"]):
							state["next_life_at"] = \
								int(state["next_life_at"]) + 1000
							state["lives"] = \
								int(state["lives"]) + 1
							events.append({
								"kind": "extra_life"})
						events.append({"kind": "score",
							"points": points,
							"pos": rock["pos"]})
						events.append({"kind": "sound",
							"name": "explode"})
						if _rand(state) < 0.07:
							state["powerups"].append({
								"pos": rock["pos"],
								"vel": Vector2(0, 140)})
						if int(state["kills"]) % 25 == 0:
							state["level"] = \
								int(state["level"]) + 1
							events.append({
								"kind": "level_clear",
								"level": int(state["level"])})
					break
		if not dead:
			bullets.append(b)
	state["bullets"] = bullets
	var powerups: Array = []
	for pu in state["powerups"]:
		pu["pos"] += pu["vel"] * dt
		if pu["pos"].y > BOARD.y + 10.0:
			continue
		if Vector2(pu["pos"]).distance_to(
				Vector2(state["ship_x"], SHIP_Y)) < 34.0:
			if int(state["weapon"]) < 3:
				state["weapon"] = int(state["weapon"]) + 1
			else:
				state["dual"] = true
			events.append({"kind": "powerup",
				"weapon": int(state["weapon"])})
			continue
		powerups.append(pu)
	state["powerups"] = powerups
	var rocks: Array = []
	for rock in state["rocks"]:
		if int(rock["hp"]) <= 0:
			continue
		if rock["kind"] == "missile":
			# Guided missile homes on the ship.
			var to_ship := Vector2(state["ship_x"], SHIP_Y) \
				- Vector2(rock["pos"])
			rock["vel"] = rock["vel"].lerp(
				to_ship.normalized() * 190.0, dt * 1.6)
		rock["pos"] += rock["vel"] * dt
		rock["angle"] = float(rock["angle"]) \
			+ float(rock["spin"]) * dt
		if rock["pos"].x < rock["radius"] \
				or rock["pos"].x > BOARD.x - rock["radius"]:
			rock["vel"].x = -rock["vel"].x
			rock["pos"].x = clampf(rock["pos"].x,
				rock["radius"], BOARD.x - rock["radius"])
		if rock["pos"].y > BOARD.y - 46.0:
			# Rock lands: costs a life, Astro Smash rule.
			events.append({"kind": "sound", "name": "landed"})
			_hit_ship(state, events)
			continue
		if float(state["invuln"]) <= 0.0 \
				and Vector2(rock["pos"]).distance_to(
					Vector2(state["ship_x"], SHIP_Y)) \
					< float(rock["radius"]) + 18.0:
			_hit_ship(state, events)
			continue
		rocks.append(rock)
	state["rocks"] = rocks
	return {"state": state, "events": events}

static func _hit_ship(state: Dictionary, events: Array) -> void:
	state["lives"] = int(state["lives"]) - 1
	state["invuln"] = 2.0
	state["dual"] = false
	state["weapon"] = 1
	events.append({"kind": "life_lost"})
	if int(state["lives"]) <= 0:
		state["over"] = true
		events.append({"kind": "game_over",
			"outcome": "game_over"})

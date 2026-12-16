extends RefCounted
## Bubble Trappers: single-screen co-op platformer, the
## priority cartridge. Pure deterministic sim implementing
## the arcade_session contract (descriptor / new_game / tick /
## presentation). No scene, no bodies: state is plain data,
## snapshot() is JSON-safe, so the host can broadcast it and
## clients send input frames only (docs/BUBBLE_TRAPPERS.md).
##
## Loop: blow bubbles, trap critters, pop the bubble before
## they escape angry, eat the fruit that drops, clear the
## room. 1-2 players local or online, optional AI partner.
## Downed players float in a rescue bubble; a partner touch
## revives, the timer running out costs a life.

const PatrolAI := preload("res://game/patrol_ai.gd")

const BOARD := Vector2(768, 624)  # 32x26 cells at 24px
const GRAVITY := 1300.0
const RUN_SPEED := 220.0
# Apex = v^2/2g = 158px: clears 120px platform gaps
# with margin. Was -520 (104px, platforms unreachable).
const JUMP_VEL := -640.0
const PLAYER_SIZE := Vector2(20, 24)
const ENEMY_SIZE := Vector2(22, 22)
const BUBBLE_RADIUS := 14.0
const BUBBLE_TRAVEL := 0.45
const BUBBLE_LIFE := 6.0
const TRAP_ESCAPE := 7.0
const FIRE_COOLDOWN := 0.35
const REVIVE_SECONDS := 10.0
const CHAIN_RADIUS := 96.0

## Platforms are one-way: jump up through, land on top.
## Rects are [x, y, w, h] pixels. Enemies: [x, y, kind].
const LEVELS := [
	{"platforms": [[0, 600, 768, 24], [96, 480, 192, 16],
			[480, 480, 192, 16], [288, 360, 192, 16],
			[96, 240, 144, 16], [528, 240, 144, 16],
			[312, 128, 144, 16]],
		"enemies": [[180, 440, "walker"], [560, 440, "walker"],
			[380, 320, "hopper"]]},
	{"platforms": [[0, 600, 768, 24], [0, 464, 240, 16],
			[528, 464, 240, 16], [192, 344, 384, 16],
			[0, 224, 192, 16], [576, 224, 192, 16],
			[288, 112, 192, 16]],
		"enemies": [[120, 424, "walker"], [640, 424, "walker"],
			[300, 304, "hopper"], [470, 304, "walker"],
			[380, 72, "hopper"]]},
	{"platforms": [[0, 600, 768, 24], [144, 496, 480, 16],
			[48, 384, 192, 16], [528, 384, 192, 16],
			[240, 272, 288, 16], [96, 160, 144, 16],
			[528, 160, 144, 16]],
		"enemies": [[240, 456, "walker"], [520, 456, "hopper"],
			[140, 344, "walker"], [620, 344, "walker"],
			[380, 232, "hopper"], [380, 560, "walker"]]},
]

static func descriptor() -> Dictionary:
	return {"id": "bubble_trappers", "title": "Bubble Trappers",
		"input": "dpad_ab", "orientation": "landscape",
		"board": [32, 26], "lives": 3, "ramp": 1.05,
		"score_unit": 10, "players": [1, 2],
		"coop": true, "ai_partner": true}

## players: 1 or 2. ai_partner adds a CPU second trapper
## when players == 1. Enemy count scales +2 per extra
## trapper so co-op is not just easier.
static func new_game(seed_value: int, difficulty: String,
		players := 1, ai_partner := false) -> Dictionary:
	var trappers := clampi(players, 1, 2)
	var state := {"seed": seed_value, "difficulty": difficulty,
		"tick": 0, "level": 1, "over": false,
		"players": [], "enemies": [], "bubbles": [],
		"fruits": [], "rand_counter": 0, "clear_timer": 0.0}
	for i in trappers:
		state["players"].append(_new_player(i, false))
	if ai_partner and trappers == 1:
		state["players"].append(_new_player(1, true))
	_load_level(state, 1)
	return state

static func _new_player(index: int, ai: bool) -> Dictionary:
	return {"index": index, "ai": ai,
		"pos": Vector2(160 + index * 448, 560),
		"vel": Vector2.ZERO, "facing": 1 if index == 0 else -1,
		"on_floor": false, "lives": 3, "score": 0,
		"state": "alive", "invuln": 0.0, "cooldown": 0.0,
		"downed_left": 0.0}

static func _load_level(state: Dictionary, level: int) -> void:
	state["level"] = level
	var data: Dictionary = LEVELS[(level - 1) % LEVELS.size()]
	state["platforms"] = data["platforms"]
	state["enemies"] = []
	state["bubbles"] = []
	state["fruits"] = []
	state["clear_timer"] = 0.0
	var extra: int = (state["players"].size() - 1) * 2
	var spawns: Array = data["enemies"].duplicate()
	for i in extra:
		# Top platforms, never on player spawn (was
		# 140,560: 20px from P1, instant downed).
		spawns.append([220 + i * 320, 150,
			"hopper" if i % 2 else "walker"])
	var speed := 55.0 * pow(1.05, float(level - 1))
	for i in spawns.size():
		var s: Array = spawns[i]
		state["enemies"].append({
			"pos": Vector2(s[0], s[1]), "vel": Vector2.ZERO,
			"dir": 1 if i % 2 == 0 else -1,
			"kind": s[2], "mode": "chase", "speed": speed,
			"state": "free", "on_floor": false})
	for p in state["players"]:
		if p["state"] != "dead":
			p["pos"] = Vector2(160 + int(p["index"]) * 448, 560)
			p["vel"] = Vector2.ZERO
			p["state"] = "alive"
			p["invuln"] = 2.0

static func _rand(state: Dictionary) -> float:
	var n := int(state["rand_counter"])
	state["rand_counter"] = n + 1
	return float(abs(hash([int(state["seed"]), n])) % 100000) \
		/ 100000.0

## Hostile-input clamp for online frames: a client cannot
## send a direction of 40 or a string where a bool belongs.
static func sanitize_frame(frame: Variant) -> Dictionary:
	var out := {"dir": Vector2i.ZERO, "a": false, "b": false,
		"a_pressed": false, "b_pressed": false}
	if not (frame is Dictionary):
		return out
	var dir: Variant = frame.get("dir", Vector2i.ZERO)
	if dir is Vector2i:
		out["dir"] = Vector2i(clampi(dir.x, -1, 1),
			clampi(dir.y, -1, 1))
	elif dir is Array and dir.size() >= 2:
		out["dir"] = Vector2i(
			clampi(int(dir[0]), -1, 1),
			clampi(int(dir[1]), -1, 1))
	for key in ["a", "b", "a_pressed", "b_pressed"]:
		var v: Variant = frame.get(key, false)
		out[key] = v is bool and v
	return out

## frames: one canonical input frame per player (AI partner
## frame is generated inside). Returns session events.
static func tick(state: Dictionary, frames: Array,
		dt: float) -> Dictionary:
	var events: Array = []
	if state.get("over", false):
		return {"state": state, "events": events}
	state["tick"] = int(state["tick"]) + 1
	dt = clampf(dt, 0.0, 1.0 / 30.0)
	var clean: Array = []
	for i in state["players"].size():
		var p: Dictionary = state["players"][i]
		if p["ai"]:
			clean.append(_ai_frame(state, p))
		elif i < frames.size():
			clean.append(sanitize_frame(frames[i]))
		else:
			clean.append(sanitize_frame({}))
	for i in state["players"].size():
		_tick_player(state, state["players"][i], clean[i],
			dt, events)
	_tick_enemies(state, dt, events)
	_tick_bubbles(state, dt, events)
	_tick_fruits(state, dt, events)
	_check_clear(state, dt, events)
	return {"state": state, "events": events}

static func _platform_rects(state: Dictionary) -> Array:
	var out: Array = []
	for r in state["platforms"]:
		out.append(Rect2(r[0], r[1], r[2], r[3]))
	return out

## One-way platform physics shared by players, enemies,
## fruit. Returns the platform landed on, or empty Rect2.
static func _physics(state: Dictionary, body: Dictionary,
		size: Vector2, dt: float) -> Rect2:
	var pos: Vector2 = body["pos"]
	var vel: Vector2 = body["vel"]
	var prev_bottom := pos.y + size.y * 0.5
	vel.y += GRAVITY * dt
	pos += vel * dt
	pos.x = clampf(pos.x, size.x * 0.5,
		BOARD.x - size.x * 0.5)
	if pos.y > BOARD.y + 20.0:
		pos.y = -20.0
	elif pos.y < -30.0:
		pos.y = BOARD.y + 10.0
	body["on_floor"] = false
	var landed := Rect2()
	if vel.y >= 0.0:
		for rect in _platform_rects(state):
			var bottom := pos.y + size.y * 0.5
			if pos.x + size.x * 0.5 > rect.position.x \
					and pos.x - size.x * 0.5 < rect.end.x \
					and prev_bottom <= rect.position.y + 1.0 \
					and bottom >= rect.position.y:
				pos.y = rect.position.y - size.y * 0.5
				vel.y = 0.0
				body["on_floor"] = true
				landed = rect
				break
	body["pos"] = pos
	body["vel"] = vel
	return landed

static func _tick_player(state: Dictionary, p: Dictionary,
		frame: Dictionary, dt: float, events: Array) -> void:
	p["invuln"] = maxf(0.0, float(p["invuln"]) - dt)
	p["cooldown"] = maxf(0.0, float(p["cooldown"]) - dt)
	if p["state"] == "dead":
		return
	if p["state"] == "downed":
		p["pos"] = Vector2(p["pos"].x,
			p["pos"].y - 40.0 * dt)
		if p["pos"].y < 60.0:
			p["pos"].y = 60.0
		p["downed_left"] = float(p["downed_left"]) - dt
		for other in state["players"]:
			if other != p and other["state"] == "alive" \
					and other["pos"].distance_to(p["pos"]) < 36.0:
				p["state"] = "alive"
				p["invuln"] = 2.0
				p["vel"] = Vector2.ZERO
				events.append({"kind": "sound",
					"name": "revive"})
				return
		if float(p["downed_left"]) <= 0.0:
			_lose_life(state, p, events)
		return
	var dir: Vector2i = frame["dir"]
	p["vel"] = Vector2(dir.x * RUN_SPEED, p["vel"].y)
	if dir.x != 0:
		p["facing"] = dir.x
	if frame["b_pressed"] and p["on_floor"]:
		p["vel"].y = JUMP_VEL
		events.append({"kind": "sound", "name": "jump"})
	_physics(state, p, PLAYER_SIZE, dt)
	if frame["a_pressed"] and float(p["cooldown"]) <= 0.0:
		p["cooldown"] = FIRE_COOLDOWN
		state["bubbles"].append({
			"pos": p["pos"] + Vector2(p["facing"] * 22, -4),
			"vel": Vector2(p["facing"] * 260, 0),
			"phase": "travel", "age": 0.0,
			"trapped": -1, "owner": int(p["index"])})
		events.append({"kind": "sound", "name": "blow"})
	# Ride a bubble: standing on a floating bubble bounces.
	for b in state["bubbles"]:
		if b["phase"] == "float" and p["vel"].y > 0.0 \
				and absf(p["pos"].x - b["pos"].x) < 20.0 \
				and absf(p["pos"].y + 12.0
					- (b["pos"].y - BUBBLE_RADIUS)) < 10.0:
			p["vel"].y = JUMP_VEL * 0.8
			events.append({"kind": "sound", "name": "bounce"})

static func _lose_life(state: Dictionary, p: Dictionary,
		events: Array) -> void:
	p["lives"] = int(p["lives"]) - 1
	events.append({"kind": "life_lost",
		"player": int(p["index"])})
	if int(p["lives"]) <= 0:
		p["state"] = "dead"
		var any_alive := false
		for other in state["players"]:
			if other["state"] != "dead":
				any_alive = true
		if not any_alive:
			state["over"] = true
			events.append({"kind": "game_over",
				"outcome": "game_over"})
	else:
		p["state"] = "alive"
		p["pos"] = Vector2(160 + int(p["index"]) * 448, 560)
		p["vel"] = Vector2.ZERO
		p["invuln"] = 2.0

static func _hurt(state: Dictionary, p: Dictionary,
		events: Array) -> void:
	if float(p["invuln"]) > 0.0 or p["state"] != "alive":
		return
	var partner_alive := false
	for other in state["players"]:
		if other != p and other["state"] == "alive":
			partner_alive = true
	if partner_alive:
		p["state"] = "downed"
		p["downed_left"] = REVIVE_SECONDS
		events.append({"kind": "sound", "name": "downed"})
	else:
		_lose_life(state, p, events)

static func _tick_enemies(state: Dictionary, dt: float,
		events: Array) -> void:
	var targets: Array = []
	for p in state["players"]:
		targets.append(p["pos"] if p["state"] == "alive"
			else null)
	for e in state["enemies"]:
		if e["state"] != "free":
			continue
		var ti := PatrolAI.nearest_target(e["pos"], targets)
		var platform := Rect2()
		for rect in _platform_rects(state):
			if absf(e["pos"].y + ENEMY_SIZE.y * 0.5
					- rect.position.y) < 4.0 \
					and e["pos"].x >= rect.position.x \
					and e["pos"].x <= rect.end.x:
				platform = rect
		e["platform"] = platform
		var decision := PatrolAI.decide(e,
			targets[ti] if ti >= 0 else Vector2.ZERO,
			ti >= 0, int(state["tick"]))
		e["dir"] = decision["dir"]
		e["vel"] = Vector2(int(e["dir"])
			* PatrolAI.speed_for(e), e["vel"].y)
		if e["kind"] == "hopper" and e["on_floor"] \
				and (decision["hop"]
					or _rand(state) < dt * 0.25):
			e["vel"].y = JUMP_VEL * 0.75
		_physics(state, e, ENEMY_SIZE, dt)
		for p in state["players"]:
			if p["state"] == "alive" \
					and p["pos"].distance_to(e["pos"]) < 30.0:
				_hurt(state, p, events)

static func _tick_bubbles(state: Dictionary, dt: float,
		events: Array) -> void:
	var keep: Array = []
	for b in state["bubbles"]:
		b["age"] = float(b["age"]) + dt
		if b["phase"] == "travel":
			b["pos"] += b["vel"] * dt
			if float(b["age"]) >= BUBBLE_TRAVEL \
					or b["pos"].x < 20.0 \
					or b["pos"].x > BOARD.x - 20.0:
				b["phase"] = "float"
				b["vel"] = Vector2.ZERO
		else:
			b["pos"].y -= 55.0 * dt
			b["pos"].x += sin(float(state["tick"]) * 0.05 \
				+ b["pos"].y * 0.01) * 18.0 * dt
			if b["pos"].y < 48.0:
				b["pos"].y = 48.0
		# Trap a free enemy.
		if int(b["trapped"]) < 0:
			for i in state["enemies"].size():
				var e: Dictionary = state["enemies"][i]
				if e["state"] == "free" \
						and e["pos"].distance_to(b["pos"]) < 30.0:
					e["state"] = "trapped"
					b["trapped"] = i
					b["phase"] = "float"
					b["age"] = 0.0
					events.append({"kind": "sound",
						"name": "trap"})
					break
		if int(b["trapped"]) >= 0:
			var e: Dictionary = state["enemies"][int(b["trapped"])]
			e["pos"] = b["pos"]
			if float(b["age"]) >= TRAP_ESCAPE:
				e["state"] = "free"
				e["mode"] = "angry"
				e["vel"] = Vector2(0, -200)
				events.append({"kind": "sound",
					"name": "escape"})
				continue
		elif float(b["age"]) >= BUBBLE_LIFE:
			continue
		keep.append(b)
	state["bubbles"] = keep
	# Pops, with chains.
	var popped: Array = []
	for b in state["bubbles"]:
		if int(b["trapped"]) < 0:
			continue
		for p in state["players"]:
			if p["state"] == "alive" \
					and p["pos"].distance_to(b["pos"]) < 34.0:
				popped.append(b)
				break
	if not popped.is_empty():
		var chain := popped.duplicate()
		for b in state["bubbles"]:
			if int(b["trapped"]) >= 0 and b not in chain:
				for c in chain:
					if b["pos"].distance_to(c["pos"]) \
							<= CHAIN_RADIUS:
						chain.append(b)
						break
		var points := 100 * chain.size()
		for b in chain:
			var e: Dictionary = state["enemies"][int(b["trapped"])]
			e["state"] = "popped"
			state["fruits"].append({"pos": b["pos"],
				"vel": Vector2(0, -120), "age": 0.0,
				"value": 50 + 50 * int(_rand(state) * 4.0)})
			state["bubbles"].erase(b)
		var owner: Dictionary = state["players"][
			clampi(int(chain[0]["owner"]), 0,
				state["players"].size() - 1)]
		owner["score"] = int(owner["score"]) + points
		events.append({"kind": "score", "points": points,
			"chain": chain.size()})
		events.append({"kind": "sound", "name": "pop"})

static func _tick_fruits(state: Dictionary, dt: float,
		events: Array) -> void:
	var keep: Array = []
	for f in state["fruits"]:
		f["age"] = float(f["age"]) + dt
		_physics(state, f, Vector2(16, 16), dt)
		var eaten := false
		for p in state["players"]:
			if p["state"] == "alive" \
					and p["pos"].distance_to(f["pos"]) < 30.0:
				p["score"] = int(p["score"]) + int(f["value"])
				events.append({"kind": "score",
					"points": int(f["value"])})
				events.append({"kind": "sound",
					"name": "fruit"})
				eaten = true
				break
		if not eaten and float(f["age"]) < 12.0:
			keep.append(f)
	state["fruits"] = keep

static func _check_clear(state: Dictionary, dt: float,
		events: Array) -> void:
	for e in state["enemies"]:
		if e["state"] in ["free", "trapped"]:
			return
	state["clear_timer"] = float(state["clear_timer"]) + dt
	if float(state["clear_timer"]) >= 1.5 \
			and not state.get("over", false):
		events.append({"kind": "level_clear",
			"level": int(state["level"])})
		_load_level(state, int(state["level"]) + 1)

## CPU partner: chase the nearest free enemy, blow when
## aligned, pop trapped bubbles, rescue a downed partner.
static func _ai_frame(state: Dictionary,
		p: Dictionary) -> Dictionary:
	var frame := {"dir": Vector2i.ZERO, "a": false, "b": false,
		"a_pressed": false, "b_pressed": false}
	if p["state"] != "alive":
		return frame
	var goal := Vector2.ZERO
	var have_goal := false
	for other in state["players"]:
		if other != p and other["state"] == "downed":
			goal = other["pos"]
			have_goal = true
	if not have_goal:
		var best := INF
		for b in state["bubbles"]:
			if int(b["trapped"]) >= 0:
				var d: float = p["pos"].distance_squared_to(
					b["pos"])
				if d < best:
					best = d
					goal = b["pos"]
					have_goal = true
	if not have_goal:
		var best := INF
		for e in state["enemies"]:
			if e["state"] == "free":
				var d: float = p["pos"].distance_squared_to(
					e["pos"])
				if d < best:
					best = d
					goal = e["pos"]
					have_goal = true
	if not have_goal:
		return frame
	var dx: float = goal.x - p["pos"].x
	var dy: float = goal.y - p["pos"].y
	if absf(dx) > 14.0:
		frame["dir"] = Vector2i(1 if dx > 0.0 else -1, 0)
	if dy < -50.0 and p["on_floor"]:
		frame["b_pressed"] = true
		frame["b"] = true
	if absf(dy) < 36.0 and absf(dx) > 30.0 \
			and absf(dx) < 220.0 \
			and signf(dx) == float(p["facing"]):
		frame["a_pressed"] = true
		frame["a"] = true
	return frame

## JSON-safe snapshot for online host broadcast and saves.
static func snapshot(state: Dictionary) -> Dictionary:
	var out := {"seed": state["seed"], "tick": state["tick"],
		"level": state["level"], "over": state["over"],
		"players": [], "enemies": [], "bubbles": [],
		"fruits": []}
	for p in state["players"]:
		out["players"].append({"index": p["index"],
			"ai": p["ai"], "pos": [p["pos"].x, p["pos"].y],
			"facing": p["facing"], "lives": p["lives"],
			"score": p["score"], "state": p["state"]})
	for e in state["enemies"]:
		out["enemies"].append({"pos": [e["pos"].x, e["pos"].y],
			"kind": e["kind"], "mode": e["mode"],
			"state": e["state"]})
	for b in state["bubbles"]:
		out["bubbles"].append({"pos": [b["pos"].x, b["pos"].y],
			"trapped": b["trapped"], "owner": b["owner"]})
	for f in state["fruits"]:
		out["fruits"].append({"pos": [f["pos"].x, f["pos"].y],
			"value": f["value"]})
	return out

## Draw list for the generic runner: rects, circles, text.
static func presentation(state: Dictionary) -> Dictionary:
	var draw: Array = []
	for rect in _platform_rects(state):
		draw.append({"kind": "rect", "pos": rect.position,
			"size": rect.size, "color": "platform"})
	for f in state["fruits"]:
		draw.append({"kind": "circle", "pos": f["pos"],
			"radius": 8.0, "color": "fruit"})
	for e in state["enemies"]:
		if e["state"] == "free":
			draw.append({"kind": "circle", "pos": e["pos"],
				"radius": 11.0,
				"color": "angry" if e["mode"] == "angry"
					else "enemy"})
	for b in state["bubbles"]:
		draw.append({"kind": "ring", "pos": b["pos"],
			"radius": BUBBLE_RADIUS,
			"color": "trapped" if int(b["trapped"]) >= 0
				else "bubble"})
	for p in state["players"]:
		if p["state"] == "dead":
			continue
		draw.append({"kind": "circle", "pos": p["pos"],
			"radius": 12.0,
			"color": "downed" if p["state"] == "downed"
				else ("player2" if int(p["index"]) == 1
					else "player1")})
	var scores: Array = []
	for p in state["players"]:
		scores.append(int(p["score"]))
	return {"draw": draw, "scores": scores,
		"level": int(state["level"]),
		"over": bool(state.get("over", false))}

extends RefCounted
## One credit of one cartridge: the session contract every
## classic game runs inside. Pure caller-applies module, ready
## to lift into the assets repo (addons/arcade/).
##
## A game module is any RefCounted with static funcs:
##   descriptor() -> Dictionary   catalog-shaped, see validate
##   new_game(seed_value, difficulty) -> Dictionary state
##   tick(state, frame, dt) -> Dictionary
##       {"state": state, "events": [ {"kind": "score",
##         "points": n}, {"kind": "life_lost"},
##         {"kind": "level_clear"}, {"kind": "game_over"} ]}
##   presentation(state) -> Dictionary   rows for the renderer
## The session owns score, lives, level, clock, pause, and the
## deterministic random stream; the game owns its board. The
## renderer owns pixels. Nobody reaches across.
##
## Determinism: same seed + same input frames = same session.
## Randomness comes only from next_rand(), seeded per credit,
## so a run is reproducible and auditable like a drop roll.

const DIFFICULTIES := ["easy", "normal", "hard"]
const DIFFICULTY_MULT := {"easy": 0.8, "normal": 1.0,
	"hard": 1.25}
const EVENT_KINDS := ["score", "life_lost", "extra_life",
	"level_clear", "game_over", "sound", "shake"]

## Contract check for a game descriptor. Returns problems,
## empty = the game may be inserted into the PC.
static func validate_descriptor(d: Dictionary) -> Array:
	var problems: Array = []
	for field in ["id", "title", "input", "orientation",
			"board", "lives", "ramp", "score_unit"]:
		if field not in d:
			problems.append("missing " + field)
	if str(d.get("id", "")).is_empty():
		problems.append("empty id")
	if int(d.get("lives", 0)) < 1:
		problems.append("lives below 1")
	if float(d.get("ramp", 0.0)) < 1.0:
		problems.append("ramp below 1")
	if int(d.get("score_unit", 0)) < 1:
		problems.append("score_unit below 1")
	return problems

static func new_session(game_id: String, seed_value: int,
		difficulty: String, lives: int) -> Dictionary:
	if difficulty not in DIFFICULTIES:
		difficulty = "normal"
	return {"game_id": game_id, "seed": seed_value,
		"difficulty": difficulty, "score": 0,
		"lives": maxi(1, lives), "level": 1,
		"clock": 0.0, "ticks": 0, "rand_counter": 0,
		"paused": false, "over": false, "outcome": ""}

## Deterministic random in [0, 1). Counter-based, so pausing
## or rendering extra frames never shifts the stream.
static func next_rand(session: Dictionary) -> float:
	var n := int(session.get("rand_counter", 0))
	session["rand_counter"] = n + 1
	var h := hash([int(session.get("seed", 0)), n,
		str(session.get("game_id", ""))])
	return float(abs(h) % 100000) / 100000.0

static func rand_range(session: Dictionary, lo: int,
		hi: int) -> int:
	if hi <= lo:
		return lo
	return lo + int(next_rand(session) * float(hi - lo + 1)) \
		% (hi - lo + 1)

## Advance the session clock one tick. Paused or finished
## sessions do not advance; that freeze is the pause contract
## menus rely on. Returns false when frozen.
static func advance(session: Dictionary, dt: float) -> bool:
	if session.get("paused", false) or session.get("over", false):
		return false
	session["clock"] = float(session.get("clock", 0.0)) \
		+ maxf(0.0, dt)
	session["ticks"] = int(session.get("ticks", 0)) + 1
	return true

static func set_paused(session: Dictionary,
		paused: bool) -> Dictionary:
	if not session.get("over", false):
		session["paused"] = paused
	return session

## Apply game events to the session. Unknown kinds are
## ignored, never fatal: a newer cartridge on an older PC
## degrades, it does not crash. Returns applied event kinds
## for the caller (sound, shake, toast).
static func apply_events(session: Dictionary,
		events: Array) -> Array:
	var applied: Array = []
	for e in events:
		if not (e is Dictionary):
			continue
		var kind := str(e.get("kind", ""))
		if kind not in EVENT_KINDS or session.get("over", false):
			continue
		match kind:
			"score":
				session["score"] = maxi(0,
					int(session["score"])
					+ int(e.get("points", 0)))
			"life_lost":
				session["lives"] = int(session["lives"]) - 1
				if int(session["lives"]) <= 0:
					session["lives"] = 0
					session["over"] = true
					session["outcome"] = "game_over"
			"extra_life":
				session["lives"] = mini(9,
					int(session["lives"]) + 1)
			"level_clear":
				session["level"] = int(session["level"]) + 1
			"game_over":
				session["over"] = true
				session["outcome"] = str(
					e.get("outcome", "game_over"))
		applied.append(kind)
	return applied

## Difficulty-scaled ramp for this session's level: the one
## number games multiply speeds and spawn rates by.
static func speed_mult(session: Dictionary,
		ramp: float) -> float:
	var base := pow(ramp,
		float(maxi(1, int(session.get("level", 1))) - 1))
	return base * float(DIFFICULTY_MULT.get(
		str(session.get("difficulty", "normal")), 1.0))

## End-of-credit summary the PC shell files into high scores
## and playtime. Caller applies; nothing is saved here.
static func summary(session: Dictionary) -> Dictionary:
	return {"game_id": session.get("game_id", ""),
		"score": int(session.get("score", 0)),
		"level": int(session.get("level", 1)),
		"seconds": float(session.get("clock", 0.0)),
		"ticks": int(session.get("ticks", 0)),
		"difficulty": session.get("difficulty", "normal"),
		"seed": int(session.get("seed", 0)),
		"outcome": session.get("outcome", "")}

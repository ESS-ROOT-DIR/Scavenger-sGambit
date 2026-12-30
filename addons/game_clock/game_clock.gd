class_name GameClockToolkit
extends RefCounted
## Game clock toolkit: the one clock gameplay cooldowns
## and deadlines read. It advances only when the game
## ticks it, live and unpaused, so pausing the game
## pauses every cooldown with it. Wall time
## (Time.get_ticks_msec) keeps expiring cooldowns
## straight through a pause panel; this clock does not.
##
## Law: a gameplay deadline is now() + seconds, never
## wall time. Real-world clocks stay real on purpose:
## anything that must keep running while paused reads
## unix/wall time instead, by caller choice.
##
## Monotonic for the whole session, never rewound:
## deadlines set in one scene stay honest in the next,
## and a fresh run clears its cooldown state instead
## of rewinding time under old deadlines.
## No singleton. Install: one preload line per caller;
## the game ticks it beside its elapsed timer.
##
## Round 138: entry points take Variant (typed args
## script-errored on junk), bool values are not
## seconds: junk ticks move nothing and junk
## deadlines fail closed, never instantly ready.
## Round 177: string/container seconds land (bool
## is not a number, padded/cased keys exact-first);
## junk still moves nothing and fails closed.

static var _now := 0.0


static func _key_name(k: Variant) -> String:
	if typeof(k) in [TYPE_STRING, TYPE_STRING_NAME]:
		return String(k).strip_edges().to_lower()
	return ""


static func _has_key(d: Dictionary, key: String) -> bool:
	if d.has(key):
		return true
	for k in d:
		if _key_name(k) == key:
			return true
	return false


## Exact key first, then padded/cased twins: an exact
## key never loses to its padded twin.
static func _fetch(d: Dictionary, key: String,
		fallback: Variant = null) -> Variant:
	if d.has(key):
		return d[key]
	for k in d:
		if _key_name(k) == key:
			return d[k]
	return fallback
## String/container numerics land; bool is not a
## number, junk reads NAN.
static func _numv(v: Variant) -> float:
	if typeof(v) == TYPE_BOOL:
		return NAN
	if typeof(v) == TYPE_INT:
		return float(v)
	if typeof(v) == TYPE_FLOAT:
		return v
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var s := String(v).strip_edges()
		if s.is_valid_float():
			return s.to_float()
		return NAN
	if v is Array and v.size() == 1:
		return _numv(v[0])
	if v is PackedFloat64Array and v.size() == 1:
		return _numv(v[0])
	if v is PackedFloat32Array and v.size() == 1:
		return _numv(v[0])
	if v is PackedInt64Array and v.size() == 1:
		return _numv(v[0])
	if v is PackedInt32Array and v.size() == 1:
		return _numv(v[0])
	if v is Dictionary:
		for key in ["value", "count", "n", "amount", "seconds", "duration", "delta", "time", "deadline", "until", "left"]:
			if _has_key(v, key):
				return _numv(_fetch(v, key))
	return NAN
## Numeric seconds only; junk reads NaN so every
## caller below fails closed on it.
static func _num(v: Variant) -> float:
	return _numv(v)


## Current game time, seconds. Frozen while paused
## because the caller simply never ticks it then.
static func now() -> float:
	return _now


## Advance game time. The caller calls this only while
## live and unpaused. Bad deltas (zero, negative, NaN,
## inf, or one that would overflow now() to inf) move
## nothing, so now() stays finite all session.
static func tick(delta: Variant) -> void:
	var step := _num(delta)
	if step > 0.0 and is_finite(step) \
			and is_finite(_now + step):
		_now += step


## Deadline `seconds` of game time from now. A NaN
## duration fails closed as an infinite deadline:
## junk never reads instantly ready. An inf duration
## is likewise never ready; negative clamps to now.
static func deadline(seconds: Variant) -> float:
	var span := _num(seconds)
	if is_nan(span):
		return INF
	return _now + maxf(span, 0.0)


## Game seconds left until a deadline, never negative.
## A NaN deadline has inf left, agreeing with
## ready(NAN) being false.
static func remaining(until: Variant) -> float:
	var target := _num(until)
	if is_nan(target):
		return INF
	return maxf(target - _now, 0.0)


## True when a deadline has arrived in game time.
## NaN and inf deadlines are never ready.
static func ready(until: Variant) -> bool:
	return _now >= _num(until)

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

static var _now := 0.0


## Current game time, seconds. Frozen while paused
## because the caller simply never ticks it then.
static func now() -> float:
	return _now


## Advance game time. The caller calls this only while
## live and unpaused. Bad deltas (zero, negative, NaN,
## inf, or one that would overflow now() to inf) move
## nothing, so now() stays finite all session.
static func tick(delta: float) -> void:
	if delta > 0.0 and is_finite(delta) \
			and is_finite(_now + delta):
		_now += delta


## Deadline `seconds` of game time from now. A NaN
## duration fails closed as an infinite deadline:
## junk never reads instantly ready. An inf duration
## is likewise never ready; negative clamps to now.
static func deadline(seconds: float) -> float:
	if is_nan(seconds):
		return INF
	return _now + maxf(seconds, 0.0)


## Game seconds left until a deadline, never negative.
## A NaN deadline has inf left, agreeing with
## ready(NAN) being false.
static func remaining(until: float) -> float:
	if is_nan(until):
		return INF
	return maxf(until - _now, 0.0)


## True when a deadline has arrived in game time.
## NaN and inf deadlines are never ready.
static func ready(until: float) -> bool:
	return _now >= until

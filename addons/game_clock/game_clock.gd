extends RefCounted
## Game clock toolkit (overnight round seven,
## 2026-12-19): the one clock gameplay cooldowns and
## deadlines read. It advances only when the match
## ticks it, live and unpaused, so pausing the game
## pauses every cooldown with it. Wall time
## (Time.get_ticks_msec) kept expiring class jump
## cooldowns, phase, charm, retaliation ICD, synergy
## ally windows, talk bubbles, and the consumable GCD
## straight through the pause panel.
##
## Law: a gameplay deadline is GameClock.now() +
## seconds, never wall time. Real-world clocks stay
## real: crops, meals, elixirs, ads, weekly reset,
## transition build budget, haptics throttle, and
## cartridge blink read unix/wall on purpose.
##
## Monotonic for the whole session, never reset by a
## run: deadlines set in one act stay honest in the
## next, and a fresh run clears its cooldown metas
## instead of rewinding time under old deadlines.
## No autoload. Install: one preload line per caller;
## the match ticks it beside elapsed.

static var _now := 0.0


## Current game time, seconds. Frozen while paused.
static func now() -> float:
	return _now


## Advance game time. The match calls this only while
## live and unpaused; pause simply never calls it.
## Bad deltas (zero, negative, NaN, inf, or one
## that would overflow now() to inf) move nothing,
## so now() stays finite all session.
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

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
## Bad deltas (zero, negative, NaN, inf) move nothing.
static func tick(delta: float) -> void:
	if delta > 0.0 and is_finite(delta):
		_now += delta


## Deadline `seconds` of game time from now.
static func deadline(seconds: float) -> float:
	return _now + maxf(seconds, 0.0)


## Game seconds left until a deadline, never negative.
static func remaining(until: float) -> float:
	return maxf(until - _now, 0.0)


## True when a deadline has arrived in game time.
static func ready(until: float) -> bool:
	return _now >= until

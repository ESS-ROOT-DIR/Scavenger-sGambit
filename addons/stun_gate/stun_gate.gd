extends RefCounted
## Stun gate toolkit (Micheal 2026-12-19, Atlas stun
## locking): every stun in the game applies through
## here. One stun lands, then the body gets an ICD
## window of real freedom after it expires; chained
## bash/leap/grapple/flash sources cannot refresh or
## re-stun inside the window, so no body locks.
## Damage still lands; only the stun is gated.
## Clock is meta countdown ticked by the game beside
## stun_left, never wall time. No autoload.
## Install: one preload line.
##
## Junk cannot lock a body (adoption slice two,
## Godot Spike guard port): NaN or infinite duration
## is refused like a bad one, junk meta clocks read
## as zero so a poisoned clock self-heals, and bad
## tick deltas move nothing.

## Freedom after a stun expires before the next
## stun can land, seconds.
const FREEDOM := 2.0

const GameClock := preload(
	"res://addons/game_clock/game_clock.gd")

## Seconds left on a meta clock. Junk or NaN meta
## reads as zero.
static func _seconds(body: Node, key: String) -> float:
	var raw: Variant = body.get_meta(key, 0.0)
	if typeof(raw) in [TYPE_INT, TYPE_FLOAT] \
			and is_finite(float(raw)) and float(raw) > 0.0:
		return float(raw)
	return 0.0

## Apply a stun. Returns true when it landed.
## Refused inside the ICD window: stun_left is left
## exactly as it was, never refreshed.
static func apply(body: Node, duration: float) -> bool:
	if body == null or duration <= 0.0 \
			or not is_finite(duration):
		return false
	# Ascension immunity: no stun lands ascended.
	var ascent: Variant = body.get_meta("ascent_until", 0.0)
	if typeof(ascent) in [TYPE_INT, TYPE_FLOAT] \
			and is_finite(float(ascent)) \
			and float(ascent) > GameClock.now():
		return false
	if _seconds(body, "stun_icd_left") > 0.0:
		return false
	body.set_meta("stun_left", maxf(
		_seconds(body, "stun_left"), duration))
	var icd := duration + FREEDOM
	body.set_meta("stun_icd_left",
		icd if is_finite(icd) else duration)
	return true

## Run the ICD clock. Caller ticks beside stun_left.
## Bad deltas (zero, negative, NaN, inf) move
## nothing: a NaN tick must not poison the clock,
## a negative one must not extend the window.
static func tick(body: Node, delta: float) -> void:
	if body == null or delta <= 0.0 \
			or not is_finite(delta):
		return
	var left := _seconds(body, "stun_icd_left")
	if left > 0.0:
		body.set_meta("stun_icd_left", left - delta)

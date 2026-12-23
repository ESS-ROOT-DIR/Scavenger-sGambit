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

## Freedom after a stun expires before the next
## stun can land, seconds.
const FREEDOM := 2.0

## Apply a stun. Returns true when it landed.
## Refused inside the ICD window: stun_left is left
## exactly as it was, never refreshed.
const GameClock := preload(
	"res://addons/game_clock/game_clock.gd")

static func apply(body: Node, duration: float) -> bool:
	if body == null or duration <= 0.0:
		return false
	# Ascension immunity: no stun lands ascended.
	if float(body.get_meta("ascent_until", 0.0)) \
			> GameClock.now():
		return false
	if float(body.get_meta("stun_icd_left", 0.0)) > 0.0:
		return false
	body.set_meta("stun_left", maxf(
		float(body.get_meta("stun_left", 0.0)), duration))
	body.set_meta("stun_icd_left", duration + FREEDOM)
	return true

## Run the ICD clock. Caller ticks beside stun_left.
static func tick(body: Node, delta: float) -> void:
	var left := float(body.get_meta("stun_icd_left", 0.0))
	if left > 0.0:
		body.set_meta("stun_icd_left", left - delta)

extends RefCounted
## Skyhook toolkit (Micheal 2026-12-19, Zephyr L7):
## grapple targets an enemy and pulls Zephyr TO the
## enemy, never reverse; the enemy does not move.
## Wall grapple anchors share the same standoff math.
## Pure geometry, no scene tree, no autoload: the
## caller owns dash state, timers, and arrival.
## Install: one preload line per caller.

## Enemy pick bounds, meters horizontal.
const MIN_RANGE := 2.5
const MAX_RANGE := 18.0
## Facing cone: dot(forward, to_foe) must beat this.
const CONE_DOT := 0.5
## Pull duration, seconds. A grapple dash is this
## long; a plain dash never inherits it.
const PULL_TIME := 0.6

## Nearest foe in the facing cone. Friends, bodies
## behind, and bodies inside MIN_RANGE never pick.
## is_friend may be an empty Callable (nobody spared).
static func pick_target(origin: Vector3, facing_yaw: float,
		candidates: Array, is_friend: Callable) -> Node3D:
	var forward := Vector3(-sin(facing_yaw), 0.0,
		-cos(facing_yaw))
	var best: Node3D = null
	var best_d := MAX_RANGE
	for foe in candidates:
		if foe == null or not is_instance_valid(foe):
			continue
		if is_friend.is_valid() and bool(is_friend.call(foe)):
			continue
		var to_foe: Vector3 = foe.global_position - origin
		to_foe.y = 0.0
		var d := to_foe.length()
		if d > MIN_RANGE and d < best_d \
				and forward.dot(to_foe.normalized()) > CONE_DOT:
			best = foe
			best_d = d
	return best

## Arrival point: standoff meters back toward the
## puller from the anchor, height above it. A
## zero-length pull (already there) anchors in
## place instead of normalizing nothing.
static func anchor_for(origin: Vector3, at: Vector3,
		standoff: float, height: float) -> Vector3:
	var toward := origin - at
	toward.y = 0.0
	if toward.length() < 0.001:
		return at + Vector3(0.0, height, 0.0)
	return at + toward.normalized() * standoff \
		+ Vector3(0.0, height, 0.0)

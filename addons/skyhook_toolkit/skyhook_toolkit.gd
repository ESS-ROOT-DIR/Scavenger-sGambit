class_name SkyhookToolkit
extends RefCounted
## Skyhook toolkit: grapple geometry. pick_target
## chooses the nearest foe in the facing cone (friends
## spared), anchor_for computes the arrival point
## standing off toward the puller. The puller travels
## TO the anchor; the anchor never moves. Wall grapple
## anchors share the same standoff math.
## Pure geometry, no scene tree, no singleton: the
## caller owns dash state, timers, and arrival.
## Ranges and cone are caller config with defaults.
## Install: one preload line per caller.
##
## Junk is inert, never poison: impostor/junk/freed
## candidates and NAN-position bodies are skipped,
## wrong-arity is_friend spares nobody and junk
## returns never spare, NAN origin/yaw picks nothing,
## junk ranges/cone read shipped or clamp, junk
## anchor inputs read zero/in-place and standoff/
## height clamp 0..100, so anchors stay finite.

## Default enemy pick bounds, meters horizontal.
const MIN_RANGE := 2.5
const MAX_RANGE := 18.0
## Default facing cone: dot(forward, to_foe) must
## beat this.
const CONE_DOT := 0.5
## Suggested pull duration, seconds. A grapple dash
## is this long; a plain dash never inherits it.
const PULL_TIME := 0.6


## Nearest foe in the facing cone. Friends, bodies
## behind, and bodies inside min_range never pick.
## is_friend may be an empty Callable (nobody spared).
static func pick_target(origin: Vector3,
		facing_yaw: float, candidates: Array,
		is_friend: Callable,
		min_range: float = MIN_RANGE,
		max_range: float = MAX_RANGE,
		cone_dot: float = CONE_DOT) -> Node3D:
	if not is_finite(facing_yaw) \
			or not origin.is_finite():
		return null
	var clean_min := clampf(min_range, 0.0, 1000.0) \
		if is_finite(min_range) else MIN_RANGE
	var clean_max := clampf(max_range, 0.0, 10000.0) \
		if is_finite(max_range) else MAX_RANGE
	var clean_cone := clampf(cone_dot, -1.0, 1.0) \
		if is_finite(cone_dot) else CONE_DOT
	var friend_ok := is_friend.is_valid() \
			and is_friend.get_argument_count() == 1
	var forward := Vector3(-sin(facing_yaw), 0.0,
			-cos(facing_yaw))
	var best: Node3D = null
	var best_d := clean_max
	for foe in candidates:
		if foe == null or not is_instance_valid(foe) \
				or not (foe is Node3D):
			continue
		if not foe.global_position.is_finite():
			continue
		if friend_ok:
			var spared: Variant = is_friend.call(foe)
			if spared is bool and spared:
				continue
		var to_foe: Vector3 = foe.global_position - origin
		to_foe.y = 0.0
		var d := to_foe.length()
		if d > clean_min and d < best_d \
				and forward.dot(to_foe.normalized()) > clean_cone:
			best = foe
			best_d = d
	return best


## Arrival point: standoff meters back toward the
## puller from the anchor, height above it. A
## zero-length pull (already there) anchors in
## place instead of normalizing nothing.
static func anchor_for(origin: Vector3, at: Vector3,
		standoff: float, height: float) -> Vector3:
	var clean_at := at if at.is_finite() else Vector3.ZERO
	var clean_origin := origin if origin.is_finite() \
		else clean_at
	var clean_standoff := clampf(standoff, 0.0, 100.0) \
		if is_finite(standoff) else 0.0
	var clean_height := clampf(height, 0.0, 100.0) \
		if is_finite(height) else 0.0
	var toward := clean_origin - clean_at
	toward.y = 0.0
	if toward.length() < 0.001:
		return clean_at + Vector3(0.0, clean_height, 0.0)
	return clean_at + toward.normalized() * clean_standoff \
		+ Vector3(0.0, clean_height, 0.0)

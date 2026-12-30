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
## Round 141: entry points take Variant (typed args
## script-errored on junk and aborted the caller),
## bool is not yaw, range, cone, standoff,
## or height, Vector2/int anchors land.
## Round 180: string/container yaw, ranges, cone,
## standoff, and height land (bool is not a number,
## padded/cased keys exact-first), single/wrapped
## candidates and friend shapes land, and array/
## dict/string origin and anchor shapes land; junk
## friend returns still never spare.

## Default enemy pick bounds, meters horizontal.
const MIN_RANGE := 2.5
const MAX_RANGE := 18.0
## Default facing cone: dot(forward, to_foe) must
## beat this.
const CONE_DOT := 0.5
## Suggested pull duration, seconds. A grapple dash
## is this long; a plain dash never inherits it.
const PULL_TIME := 0.6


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
		for key in ["value", "count", "n", "yaw", "facing_yaw", "min_range", "max_range", "cone_dot", "cone", "standoff", "height", "range", "distance"]:
			if _has_key(v, key):
				return _numv(_fetch(v, key))
	return NAN
static func _num(v: Variant, fallback: float) -> float:
	var n := _numv(v)
	return fallback if is_nan(n) else n


## Vector3 passes, int twin converts, Vector2 reads
## as flat (x, 0, y), array/dict/string/wrapped
## shapes land (padded/cased keys exact-first);
## anything else is a NAN vector the finite checks
## below refuse.
static func _vec3(v: Variant) -> Vector3:
	match typeof(v):
		TYPE_VECTOR3:
			return v
		TYPE_VECTOR3I:
			return Vector3(v)
		TYPE_VECTOR2:
			return Vector3(v.x, 0.0, v.y)
		TYPE_VECTOR2I:
			return Vector3(float(v.x), 0.0, float(v.y))
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var s := String(v).strip_edges() \
			.trim_prefix("(").trim_suffix(")")
		var parts := s.split(",")
		if parts.size() in [2, 3]:
			var nums := []
			for part in parts:
				nums.append(_numv(part))
			return _vec3(nums)
		return Vector3(NAN, NAN, NAN)
	if v is PackedFloat64Array \
			or v is PackedFloat32Array \
			or v is PackedInt64Array \
			or v is PackedInt32Array:
		return _vec3(Array(v))
	if v is Array:
		if v.size() == 1:
			return _vec3(v[0])
		if v.size() in [2, 3]:
			var x := _numv(v[0])
			var y := 0.0 if v.size() == 2 else _numv(v[1])
			var z := _numv(v[1]) if v.size() == 2 \
				else _numv(v[2])
			return Vector3(x, y, z)
		return Vector3(NAN, NAN, NAN)
	if v is Dictionary:
		if _has_key(v, "x") or _has_key(v, "y") \
				or _has_key(v, "z"):
			return Vector3(_numv(_fetch(v, "x", 0.0)),
				_numv(_fetch(v, "y", 0.0)),
				_numv(_fetch(v, "z", 0.0)))
		for key in ["anchor", "at", "position",
				"origin", "vector", "target", "value"]:
			if _has_key(v, key):
				return _vec3(_fetch(v, key))
		if v.size() == 1:
			return _vec3(v.values()[0])
	return Vector3(NAN, NAN, NAN)
## Candidate list, a single foe, or a wrapped/keyed
## shape holding either; junk reads empty.
static func _candidates(v: Variant) -> Array:
	if v is Array:
		return v
	if v is Dictionary:
		for key in ["candidates", "foes", "targets",
				"value"]:
			if _has_key(v, key):
				return _candidates(_fetch(v, key))
		if v.size() == 1:
			return _candidates(v.values()[0])
		return []
	if is_instance_valid(v) and v is Node3D:
		return [v]
	return []


## Foe body, or a single/wrapped/keyed shape holding
## it; anything else is skipped.
static func _foe(v: Variant) -> Node3D:
	if v is Array and v.size() == 1:
		return _foe(v[0])
	if v is Dictionary:
		for key in ["foe", "node", "body", "target",
				"value"]:
			if _has_key(v, key):
				return _foe(_fetch(v, key))
		if v.size() == 1:
			return _foe(v.values()[0])
		return null
	if not is_instance_valid(v):
		return null
	return v if v is Node3D else null


## Friend callable, or a wrapped/keyed shape holding
## it; anything else spares nobody.
static func _friend(v: Variant) -> Variant:
	if v is Array and v.size() == 1:
		return _friend(v[0])
	if v is Dictionary:
		for key in ["is_friend", "friend", "value"]:
			if _has_key(v, key):
				return _friend(_fetch(v, key))
		if v.size() == 1:
			return _friend(v.values()[0])
	return v
## Nearest foe in the facing cone. Friends, bodies
## behind, and bodies inside min_range never pick.
## is_friend may be an empty Callable (nobody spared).
static func pick_target(origin: Variant,
		facing_yaw: Variant, candidates: Variant,
		is_friend: Variant,
		min_range: Variant = MIN_RANGE,
		max_range: Variant = MAX_RANGE,
		cone_dot: Variant = CONE_DOT) -> Node3D:
	origin = _vec3(origin)
	var yaw := _num(facing_yaw, NAN)
	if not is_finite(yaw) or not origin.is_finite():
		return null
	var cand_list := _candidates(candidates)
	var min_raw := _num(min_range, NAN)
	var clean_min := clampf(min_raw, 0.0, 1000.0) \
		if is_finite(min_raw) else MIN_RANGE
	var max_raw := _num(max_range, NAN)
	var clean_max := clampf(max_raw, 0.0, 10000.0) \
		if is_finite(max_raw) else MAX_RANGE
	var cone_raw := _num(cone_dot, NAN)
	var clean_cone := clampf(cone_raw, -1.0, 1.0) \
		if is_finite(cone_raw) else CONE_DOT
	is_friend = _friend(is_friend)
	var friend_ok: bool = typeof(is_friend) == TYPE_CALLABLE \
			and is_friend.is_valid() \
			and is_friend.get_argument_count() == 1
	var forward := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var best: Node3D = null
	var best_d := clean_max
	for entry in cand_list:
		var foe := _foe(entry)
		if foe == null:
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
static func anchor_for(origin: Variant, at: Variant,
		standoff: Variant, height: Variant) -> Vector3:
	var at_v := _vec3(at)
	var origin_v := _vec3(origin)
	var clean_at := at_v if at_v.is_finite() else Vector3.ZERO
	var clean_origin := origin_v if origin_v.is_finite() \
		else clean_at
	var stand_raw := _num(standoff, NAN)
	var clean_standoff := clampf(stand_raw, 0.0, 100.0) \
		if is_finite(stand_raw) else 0.0
	var height_raw := _num(height, NAN)
	var clean_height := clampf(height_raw, 0.0, 100.0) \
		if is_finite(height_raw) else 0.0
	var toward := clean_origin - clean_at
	toward.y = 0.0
	if toward.length() < 0.001:
		return clean_at + Vector3(0.0, clean_height, 0.0)
	return clean_at + toward.normalized() * clean_standoff \
		+ Vector3(0.0, clean_height, 0.0)

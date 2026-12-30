class_name FloorClampToolkit
extends RefCounted
## Floor clamp: settle a body that sank below the
## terrain floor without the bounce loop. Lifting a
## sunk body well above the floor and letting
## gravity drop it back into a slope repeats
## forever, so: lift only past a sink threshold,
## settle just above the floor with damped vertical
## velocity, and a per-body cooldown stops repeat
## lifts. Deep under-map bodies rescue immediately,
## cooldown or not. A grounded body never lifts:
## on a steep slope the origin can read below the
## floor height while the capsule rests on the
## face, and the physics floor is the truth there.
## Pure decision; caller owns bodies and terrain.
## Install: one preload line.
##
## Junk is inert, never a launch: settle offset clamps
## 0..10 (never below the floor), settle vy clamps
## -100..0 (damped, never launched up), threshold
## never exceeds the deep sink (deep rescue always
## reachable), cooldown caps at an hour, and junk
## tuning reads shipped. Junk heights never lift.
## Round 139: entry point takes Variant (typed args
## script-errored on junk), bool is not a
## height or tuning, on_floor counts only as an
## explicit bool, and a junk clock cools down
## instead of bypassing the cooldown.
## Round 178: string/container heights, clock, and
## tuning land (bool is not a number, padded/cased
## keys exact-first); on_floor stays explicit bool
## only and a junk clock still cools down.

const DEFAULT_SINK_THRESHOLD := 0.5
const DEFAULT_SETTLE_OFFSET := 0.05
const DEFAULT_SETTLE_VY := -0.5
const DEFAULT_COOLDOWN_SECONDS := 1.0
const DEFAULT_DEEP_SINK := 3.0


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
		for key in ["value", "count", "n", "amount", "y", "height", "floor_y", "now", "last_lift", "threshold", "offset", "vy", "cooldown", "deep", "seconds", "time"]:
			if _has_key(v, key):
				return _numv(_fetch(v, key))
	return NAN
static func _num(v: Variant) -> float:
	return _numv(v)


## Finite numeric tuning clamped, else shipped.
static func _tune(v: Variant, shipped: float,
		lo: float, hi: float) -> float:
	var n := _num(v)
	if not is_finite(n):
		return shipped
	return clampf(n, lo, hi)


## y/floor_y world heights, now/last_lift clock
## seconds. Returns {lift, y, vy}: lift true means
## settle the body at y with vertical velocity vy,
## and stamp last_lift. Junk heights never lift.
static func decide(y: Variant, floor_y: Variant,
		now: Variant, last_lift: Variant,
		on_floor: Variant = false,
		sink_threshold: Variant = DEFAULT_SINK_THRESHOLD,
		settle_offset: Variant = DEFAULT_SETTLE_OFFSET,
		settle_vy: Variant = DEFAULT_SETTLE_VY,
		cooldown_seconds: Variant = DEFAULT_COOLDOWN_SECONDS,
		deep_sink: Variant = DEFAULT_DEEP_SINK) -> Dictionary:
	var yy := _num(y)
	var rest_y := 0.0 if is_nan(yy) else yy
	var grounded: bool = typeof(on_floor) == TYPE_BOOL \
		and on_floor
	if grounded or not is_finite(yy) \
			or not is_finite(_num(floor_y)):
		return {"lift": false, "y": rest_y, "vy": 0.0}
	var fy := _num(floor_y)
	var deep := _tune(deep_sink, DEFAULT_DEEP_SINK,
		0.0, 10000.0)
	var threshold := _tune(sink_threshold,
		minf(DEFAULT_SINK_THRESHOLD, deep), 0.0, deep)
	var sink := fy - yy
	if sink <= threshold:
		return {"lift": false, "y": yy, "vy": 0.0}
	var cooldown := _tune(cooldown_seconds,
		DEFAULT_COOLDOWN_SECONDS, 0.0, 3600.0)
	if sink <= deep:
		var span := _num(now) - _num(last_lift)
		if is_nan(span) or span < cooldown:
			return {"lift": false, "y": yy, "vy": 0.0}
	var offset := _tune(settle_offset,
		DEFAULT_SETTLE_OFFSET, 0.0, 10.0)
	var vy := _tune(settle_vy, DEFAULT_SETTLE_VY,
		-100.0, 0.0)
	return {"lift": true, "y": fy + offset, "vy": vy}

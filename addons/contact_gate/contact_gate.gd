class_name ContactGateToolkit
extends RefCounted
## Contact gate toolkit: per-target hit interval for
## continuous contact damage (orbital blades, fire
## or sanctuary zones). Frame rate is not a stat:
## without this, per-frame contact hits scale DPS
## with the frame-cap setting, and delta-sized
## damage floors to a minimum per frame in Health.
## The caller owns the gate dictionary (state dict,
## body meta, or a plain var), advances it by the
## same delta that ticks the contact, and asks
## try_hit before each hit. Keys are caller-chosen
## (target instance id, or target+kind so overlapping
## zones share one tick).
## No singleton, no scene tree.
## Install: one preload line per caller.
##
## Junk is inert, never a script error: huge
## finite intervals and poisoned gate values cap
## at MAX_INTERVAL; only INF blocks for good.
## Round 139: entry points take Variant (typed args
## script-errored on junk and aborted the caller),
## bool is not seconds, a junk gate fails
## closed instead of admitting every hit.
## Round 178: string/container interval, delta, and
## gate values land (bool is not a number, padded/
## cased keys exact-first), wrapped gates land;
## junk gates still fail closed.

## Suggested seconds between contact-weapon hits on
## one target: a hit every quarter second reads the
## same DPS at any frame cap.
const CONTACT_INTERVAL := 0.25
## Suggested zone tick: damage applies in half-second
## ticks at the written DPS, so a minimum-damage
## floor never inflates a delta-sized hit.
const ZONE_INTERVAL := 0.5
## Hard cap on a finite interval/gate value,
## seconds: finite must never read as permanent.
const MAX_INTERVAL := 3600.0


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
		for key in ["value", "count", "n", "amount", "seconds", "interval", "delta", "left", "time"]:
			if _has_key(v, key):
				return _numv(_fetch(v, key))
	return NAN
static func _num(v: Variant, fallback: float) -> float:
	var n := _numv(v)
	return fallback if is_nan(n) else n


## Caller gate dict, or a wrapped shape holding it;
## anything else reads null and fails closed.
static func _gate(v: Variant) -> Variant:
	if typeof(v) == TYPE_DICTIONARY:
		for key in ["gate", "gates", "state"]:
			if _has_key(v, key):
				var inner: Variant = _fetch(v, key)
				if typeof(inner) == TYPE_DICTIONARY:
					return inner
		return v
	if v is Array and v.size() == 1:
		return _gate(v[0])
	return null


## Tick every open gate down by delta; expired gates
## erase. Bad deltas move nothing; junk values erase
## instead of erroring. An inf gate never expires:
## that key hit its once, for good.
static func advance(gate_in: Variant, delta: Variant) -> void:
	var gate: Variant = _gate(gate_in)
	if gate == null:
		return
	var step := _num(delta, NAN)
	if step <= 0.0 or not is_finite(step):
		return
	for key in gate.keys():
		var raw := _numv(gate[key])
		if is_nan(raw):
			gate.erase(key)
			continue
		if raw == INF:
			continue
		var left := minf(raw, MAX_INTERVAL) - step
		if left <= 0.0:
			gate.erase(key)
		else:
			gate[key] = left


## True (and the gate re-arms for `interval`) when
## this key may hit now; false while its interval
## still runs. A zero, negative, NaN, or junk
## interval never blocks the next hit; an inf
## interval blocks it for good. A junk gate admits
## nothing: no gate, no hit.
static func try_hit(gate_in: Variant, key: Variant,
		interval: Variant) -> bool:
	var gate: Variant = _gate(gate_in)
	if gate == null:
		return false
	var raw := _numv(gate.get(key, 0.0))
	if raw > 0.0:
		if is_finite(raw) and raw > MAX_INTERVAL:
			gate[key] = MAX_INTERVAL
		return false
	var span := _num(interval, 0.0)
	gate[key] = INF if span == INF else \
		(clampf(span, 0.0, MAX_INTERVAL) \
		if is_finite(span) else 0.0)
	return true

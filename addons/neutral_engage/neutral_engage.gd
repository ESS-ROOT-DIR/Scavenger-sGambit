class_name NeutralEngageToolkit
extends RefCounted
## Neutral engage: disposition policy for who hunts
## the player. Enemies always engage. A neutral
## engages on a caller-rolled chance (default half
## the enemy rate, rolled once per encounter), and
## full defense while provoked: a player attack
## stamps a linger window that overrides the roll.
## Friendly and unknown dispositions never engage.
## Pure decision; caller owns bodies, rolls, clocks.
## Install: one preload line.
##
## Junk is inert, never a hunt: dispositions normalize
## (case/whitespace), rolls outside 0..1 never engage
## unprovoked, linger caps at a day and never
## overflows the stamp to INF, junk chance reads
## shipped. Friendly and unknown never engage.
## Round 140: entry points take Variant (typed args
## script-errored on junk and aborted the caller),
## bool is not a roll, chance, or clock, a
## junk clock stamps NAN, never a provoked window.
## Round 179: string/container roll, chance, clocks,
## and stamp land (bool is not a number, padded/
## cased keys exact-first), wrapped disposition
## shapes land; friendly and unknown still never
## engage and a junk clock still stamps NAN.

const DEFAULT_ENGAGE_CHANCE := 0.5
const DEFAULT_DEFENSE_LINGER := 10.0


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
		for key in ["value", "count", "n", "amount", "roll", "chance", "engage_chance", "now", "until", "provoked_until", "linger", "seconds", "time"]:
			if _has_key(v, key):
				return _numv(_fetch(v, key))
	return NAN
static func _num(v: Variant, fallback: float) -> float:
	var n := _numv(v)
	return fallback if is_nan(n) else n
## Disposition word, or a single/wrapped/keyed shape
## holding it; anything else reads empty and never
## engages.
static func _kind(v: Variant) -> String:
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		return String(v).strip_edges().to_lower()
	if v is Array and v.size() == 1:
		return _kind(v[0])
	if v is Dictionary:
		for key in ["disposition", "kind", "type",
				"value"]:
			if _has_key(v, key):
				return _kind(_fetch(v, key))
		if v.size() == 1:
			return _kind(v.values()[0])
	return ""


## Clock time full defense ends after a hit attempt
## at now. Negative linger clamps to now. A junk
## now stamps NAN; junk linger reads shipped.
static func provoked_until(now: Variant,
		linger: Variant = DEFAULT_DEFENSE_LINGER) -> float:
	var at := _num(now, NAN)
	if is_nan(at):
		return NAN
	if not is_finite(at) or at > 1000000000000000.0:
		return at
	var raw := _num(linger, DEFAULT_DEFENSE_LINGER)
	var hold := clampf(raw, 0.0, 86400.0) if is_finite(raw) else 0.0
	return at + hold


## roll: the neutral's engage roll in [0,1), rolled
## once per encounter by the caller.
## provoked_until_at: clock time defense ends, -1 if
## never provoked. now: clock seconds.
static func hunts_player(disposition: Variant,
		roll: Variant, provoked_until_at: Variant,
		now: Variant,
		engage_chance: Variant = DEFAULT_ENGAGE_CHANCE) -> bool:
	var kind := _kind(disposition)
	match kind:
		"enemy", "aggressive":
			return true
		"neutral":
			var at := _num(now, NAN)
			var until := _num(provoked_until_at, NAN)
			if is_finite(at) and is_finite(until) and at < until:
				return true
			var rolled := _num(roll, NAN)
			if not is_finite(rolled) or rolled < 0.0 or rolled > 1.0:
				return false
			var chance := _num(engage_chance, DEFAULT_ENGAGE_CHANCE)
			if not is_finite(chance):
				chance = DEFAULT_ENGAGE_CHANCE
			return rolled < clampf(chance, 0.0, 1.0)
		_:
			return false

extends RefCounted
## Contact gate: per-foe hit interval for continuous
## contact damage (orbital blades, fire/sanctuary
## zones). Frame rate is not a stat: without this,
## per-frame contact hits scaled DPS with the
## frame-cap setting (30/60/Max), and delta damage
## floored to 1 per frame in Health. Caller owns the
## gate dictionary (state dict, body meta, or a main
## var), advances it by the same delta that ticks the
## contact, and asks try_hit before each hit. Keys
## are caller-chosen (foe instance id, or foe+kind so
## overlapping zones share one tick). No autoload;
## install is one preload line.

## Seconds between orbital blade contact hits on one
## foe, player and rival blades alike (shaping: 6
## damage per hit reads 24 DPS at full contact,
## whatever the frame cap).
const ORBITAL_INTERVAL := 0.25
## Zone damage applies in half-second ticks at the
## written DPS, so the Health min-1 floor never
## inflates a delta-sized hit.
const ZONE_INTERVAL := 0.5

## Bad deltas move nothing (adoption slice
## five): a NaN delta used to poison every gate
## to NaN, and NaN > 0 is false, so contact hit
## every frame. Junk values erase; an inf gate
## never expires.
static func advance(gate: Dictionary, delta: float) -> void:
	if delta <= 0.0 or not is_finite(delta):
		return
	for key in gate.keys():
		var raw: Variant = gate[key]
		if typeof(raw) not in [TYPE_INT, TYPE_FLOAT] \
				or is_nan(float(raw)):
			gate.erase(key)
			continue
		if float(raw) == INF:
			continue
		var left := float(raw) - delta
		if left <= 0.0:
			gate.erase(key)
		else:
			gate[key] = left

## Zero, negative, or NaN interval never blocks
## the next hit; inf blocks it for good. A junk
## stored value never blocks either.
static func try_hit(gate: Dictionary, key: Variant,
		interval: float) -> bool:
	var raw: Variant = gate.get(key, 0.0)
	if typeof(raw) in [TYPE_INT, TYPE_FLOAT] \
			and float(raw) > 0.0:
		return false
	gate[key] = INF if interval == INF else \
		(maxf(interval, 0.0) if is_finite(interval) else 0.0)
	return true

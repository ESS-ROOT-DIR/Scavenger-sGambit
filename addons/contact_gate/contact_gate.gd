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

static func advance(gate: Dictionary, delta: float) -> void:
	if delta <= 0.0:
		return
	for key in gate.keys():
		var left := float(gate[key]) - delta
		if left <= 0.0:
			gate.erase(key)
		else:
			gate[key] = left

static func try_hit(gate: Dictionary, key: Variant,
		interval: float) -> bool:
	if float(gate.get(key, 0.0)) > 0.0:
		return false
	gate[key] = maxf(interval, 0.0)
	return true

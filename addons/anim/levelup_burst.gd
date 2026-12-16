extends Node
## Level-up / skill unlock burst, as data: expanding ring, rising
## motes, banner scale punch that settles. Scene wiring in main.gd:
##   var burst := LevelupBurst.new(); add_child(burst)
##   burst.trigger(level)  # or trigger(0, "Skill unlocked")
##   # per frame: ring.scale = burst.ring_scale(); ring alpha burst.ring_alpha()
##   #   banner.scale = Vector2.ONE * burst.banner_scale()
##   #   banner.modulate.a = burst.banner_alpha()
##   #   motes: for i in burst.mote_count(): pos = burst.mote_offset(i)
##   burst.finished.connect(hide_banner)

signal finished

const DURATION := 1.5
const RING_TIME := 0.7
const BANNER_IN := 0.28
const BANNER_HOLD := 0.85
const MOTES := 18

var reduced_motion := false
var level := 0
var label := ""
var _elapsed := -1.0
var _mote_seeds: Array = []
var _stats := {"triggers": 0, "finishes": 0, "peak_ring": 0.0}

func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261215
	for i in MOTES:
		_mote_seeds.append([rng.randf_range(0.0, TAU),
			rng.randf_range(0.35, 1.0), rng.randf_range(0.0, 0.35)])

func stats() -> Dictionary:
	var out := _stats.duplicate()
	out["elapsed"] = _elapsed
	out["active"] = active()
	return out

func trigger(new_level: int = 0, text: String = "") -> void:
	level = new_level
	label = text if text != "" else "Level %d" % new_level
	_elapsed = 0.0
	_stats["triggers"] += 1
	if reduced_motion:
		# Subtle: banner simply present, no ring/motes motion.
		_elapsed = BANNER_IN
		_stats["peak_ring"] = 0.0

func active() -> bool:
	return _elapsed >= 0.0 and _elapsed < DURATION

func done() -> bool:
	return _elapsed >= DURATION

func _process(delta: float) -> void:
	tick(delta)

func tick(delta: float) -> void:
	if not active():
		return
	_elapsed = minf(_elapsed + delta, DURATION)
	_stats["peak_ring"] = maxf(float(_stats["peak_ring"]), ring_scale().x)
	if done():
		_stats["finishes"] += 1
		finished.emit()

func _ease_out(t: float) -> float:
	var c := clampf(t, 0.0, 1.0)
	return 1.0 - pow(1.0 - c, 3.0)

## Ring expands in XZ only, thin Y, same rule as VfxPool rings.
func ring_scale() -> Vector3:
	if reduced_motion or _elapsed < 0.0:
		return Vector3.ZERO
	var t := _ease_out(_elapsed / RING_TIME)
	var r := lerpf(0.4, 3.2, t)
	return Vector3(r, 0.22, r)

func ring_alpha() -> float:
	if reduced_motion or _elapsed < 0.0:
		return 0.0
	return 0.9 * (1.0 - clampf(_elapsed / RING_TIME, 0.0, 1.0))

## Banner punches in oversized, settles to 1.0, holds, fades.
func banner_scale() -> float:
	if _elapsed < 0.0:
		return 0.0
	if reduced_motion:
		return 1.0
	var t := clampf(_elapsed / BANNER_IN, 0.0, 1.0)
	# Overshoot ease: peaks ~1.18 then settles exactly 1.0.
	return 1.0 + sin(t * PI) * 0.18 * (1.0 - t * 0.4) if t < 1.0 else 1.0

func banner_alpha() -> float:
	if _elapsed < 0.0:
		return 0.0
	if _elapsed < BANNER_IN:
		return _ease_out(_elapsed / BANNER_IN)
	var fade_start := BANNER_IN + BANNER_HOLD
	if _elapsed > fade_start:
		return 1.0 - clampf((_elapsed - fade_start) / (DURATION - fade_start),
			0.0, 1.0)
	return 1.0

func mote_count() -> int:
	return 0 if reduced_motion else MOTES

## Deterministic rising mote offset from the player, index-seeded.
func mote_offset(index: int) -> Vector3:
	if reduced_motion or _elapsed < 0.0 or index < 0 or index >= MOTES:
		return Vector3.ZERO
	var seed_data: Array = _mote_seeds[index]
	var t := clampf((_elapsed - float(seed_data[2])) / 1.1, 0.0, 1.0)
	var angle := float(seed_data[0]) + t * 1.6
	var radius := float(seed_data[1]) * (0.5 + t * 0.7)
	return Vector3(cos(angle) * radius, t * 2.4, sin(angle) * radius)

func mote_alpha(index: int) -> float:
	if reduced_motion or _elapsed < 0.0 or index < 0 or index >= MOTES:
		return 0.0
	var seed_data: Array = _mote_seeds[index]
	var t := clampf((_elapsed - float(seed_data[2])) / 1.1, 0.0, 1.0)
	return sin(t * PI)

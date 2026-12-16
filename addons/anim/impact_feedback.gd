extends Node
## Impact feedback: hit-stop plus trauma camera shake, as data.
## Scene wiring in main.gd:
##   var impact := ImpactFeedback.new(); add_child(impact)
##   impact.trigger("crit")                 # at the event site
##   Engine.time_scale = impact.time_scale()  # once per frame
##   cam.position += impact.shake_offset()    # after camera placement
## Own seeded RNG: visual shake must never roll the world RNG,
## or camera motion would shift seeded fights.

## event -> [hit_stop_seconds, trauma_added]
const EVENTS := {
	"hit": [0.03, 0.12],
	"crit": [0.07, 0.30],
	"kill": [0.09, 0.35],
	"slam": [0.08, 0.55],
	"landing": [0.04, 0.25],
	"damaged": [0.05, 0.40],
	"rocket": [0.03, 0.30],
	"blink": [0.02, 0.08],
	"level_up": [0.06, 0.15],
	"death": [0.14, 0.70],
}
const TRAUMA_DECAY := 1.6
const MAX_OFFSET := 0.5
const HIT_STOP_SCALE := 0.05

var reduced_motion := false
var _trauma := 0.0
var _hit_stop_left := 0.0
var _rng := RandomNumberGenerator.new()
var _offset := Vector3.ZERO
var _roll := 0.0
var _stats := {"events": 0, "hit_stops": 0, "peak_trauma": 0.0,
	"suppressed_shakes": 0, "unknown": 0}

func _init(seed_value: int = 12345) -> void:
	_rng.seed = seed_value

func stats() -> Dictionary:
	var out := _stats.duplicate()
	out["trauma"] = _trauma
	out["hit_stop_left"] = _hit_stop_left
	return out

static func event_data(name: String) -> Array:
	return EVENTS.get(name, [])

## Fire an impact event. Hit-stop extends to the longest pending
## freeze, never stacks additively. Trauma accumulates, capped 1.
func trigger(name: String, strength: float = 1.0) -> bool:
	var entry: Array = EVENTS.get(name, [])
	if entry.is_empty():
		_stats["unknown"] += 1
		return false
	_stats["events"] += 1
	var stop := float(entry[0]) * clampf(strength, 0.2, 1.5)
	if reduced_motion:
		# Hit-stop stays readable, just shorter; shake is zeroed.
		stop = maxf(stop * 0.6, 0.02)
		_stats["suppressed_shakes"] += 1
	else:
		_trauma = clampf(_trauma + float(entry[1]) * strength, 0.0, 1.0)
		_stats["peak_trauma"] = maxf(float(_stats["peak_trauma"]), _trauma)
	if stop > _hit_stop_left:
		_hit_stop_left = stop
		_stats["hit_stops"] += 1
	return true

## Engine.time_scale the scene should apply this frame.
func time_scale() -> float:
	return HIT_STOP_SCALE if _hit_stop_left > 0.0 else 1.0

func frozen() -> bool:
	return _hit_stop_left > 0.0

func trauma() -> float:
	return _trauma

## Current camera offset. Zero when reduced motion or trauma spent.
func shake_offset() -> Vector3:
	return Vector3.ZERO if reduced_motion else _offset

func shake_roll() -> float:
	return 0.0 if reduced_motion else _roll

func _process(delta: float) -> void:
	tick(delta)

## Advance hit-stop and trauma. Hit-stop ticks in real time: the
## caller passes unscaled delta, or the freeze would feed itself.
func tick(delta: float) -> void:
	_hit_stop_left = maxf(_hit_stop_left - delta, 0.0)
	_trauma = maxf(_trauma - TRAUMA_DECAY * delta, 0.0)
	if _trauma <= 0.0 or reduced_motion:
		_offset = Vector3.ZERO
		_roll = 0.0
		return
	var amp := _trauma * _trauma * MAX_OFFSET
	_offset = Vector3(_rng.randf_range(-1.0, 1.0),
		_rng.randf_range(-1.0, 1.0), 0.0) * amp
	_roll = _rng.randf_range(-1.0, 1.0) * _trauma * _trauma * 0.06

func reset() -> void:
	_trauma = 0.0
	_hit_stop_left = 0.0
	_offset = Vector3.ZERO
	_roll = 0.0
	_stats = {"events": 0, "hit_stops": 0, "peak_trauma": 0.0,
		"suppressed_shakes": 0, "unknown": 0}

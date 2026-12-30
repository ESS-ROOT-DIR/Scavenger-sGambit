extends RefCounted
## Jump rules shared by the 2D and 3D motors. "Up" is positive here.
##
## Junk cannot void or poison the jump: every feel number is
## read through a guarded clamp (coyote/buffer 0..0.5, cut
## 0..1, fall scale 0..10, max fall junk reads 25), a NAN
## delta is inert and delta clamps 0..1, up_speed NAN reads 0,
## and a null/impostor feel jumps on the shipped defaults.
## A pixel_units feel widens the speed bands to pixel scale
## (max fall junk reads 900); metre bands stay exact.

signal jumped
signal landed

var feel: Resource
var _coyote := 0.0
var _buffer := 0.0
var _was_on_floor := true
var _rising := false

func _init(p_feel: Resource) -> void:
	feel = p_feel

## Guarded feel read: null/impostor feel, a missing or junk
## property, and NAN all read the shipped default; the rest
## clamps to its sane band.
func _num(prop: String, fallback: float,
		lo: float, hi: float) -> float:
	if feel == null:
		return fallback
	var raw: Variant = feel.get(prop)
	if typeof(raw) not in [TYPE_INT, TYPE_FLOAT] \
			or is_nan(float(raw)):
		return fallback
	return clampf(float(raw), lo, hi)

func _pixel() -> bool:
	return feel != null and feel.get("pixel_units") == true

func _derived(method: String, fallback: float) -> float:
	if feel != null and feel.has_method(method):
		var raw: Variant = feel.call(method)
		if typeof(raw) in [TYPE_INT, TYPE_FLOAT] \
				and is_finite(float(raw)) and float(raw) >= 0.0:
			return minf(float(raw), 10000.0 if _pixel() else 500.0)
	return fallback

func _clean_up(up_speed: float) -> float:
	if is_nan(up_speed):
		return 0.0
	var cap := 5000.0 if _pixel() else 100.0
	return clampf(up_speed, -cap, cap)

func press() -> void:
	_buffer = _num("jump_buffer", 0.12, 0.0, 0.5)

## Spawn-clean: no buffered/coyote jump rides a
## respawn or transition into the next life.
func reset() -> void:
	_coyote = 0.0
	_buffer = 0.0
	_was_on_floor = false
	_rising = false

func release(up_speed: float) -> float:
	var up := _clean_up(up_speed)
	if _rising and up > 0.0:
		_rising = false
		return up * _num("jump_cut", 0.45, 0.0, 1.0)
	return up

func step(up_speed: float, on_floor: bool, delta: float) -> float:
	# NAN delta is inert; the 1s cap spends coyote/buffer and
	# slams to max fall through a hitch, never reverses time.
	var step_delta := 0.0 if is_nan(delta) \
		else clampf(delta, 0.0, 1.0)
	var up := _clean_up(up_speed)
	if is_nan(_coyote):
		_coyote = 0.0
	if is_nan(_buffer):
		_buffer = 0.0
	_coyote = clampf(_coyote, 0.0, 0.5)
	_buffer = clampf(_buffer, 0.0, 0.5)
	if on_floor and not _was_on_floor:
		landed.emit()
	_was_on_floor = on_floor
	_coyote = _num("coyote_time", 0.10, 0.0, 0.5) if on_floor \
		else maxf(_coyote - step_delta, 0.0)
	if _buffer > 0.0 and _coyote > 0.0:
		_buffer = 0.0
		_coyote = 0.0
		_rising = true
		jumped.emit()
		up = _derived("jump_speed",
			2.0 * 140.0 / 0.38 if _pixel() else 2.0 * 2.0 / 0.38)
	_buffer = maxf(_buffer - step_delta, 0.0)
	if on_floor and not _rising:
		return 0.0
	var g: float = _derived("gravity",
		2.0 * 140.0 / (0.38 * 0.38) if _pixel()
		else 2.0 * 2.0 / (0.38 * 0.38))
	if up <= 0.0:
		_rising = false
		g *= _num("fall_gravity_scale", 1.6, 0.0, 10.0)
	var fall_default := 900.0 if _pixel() else 25.0
	var max_fall := _num("max_fall_speed", fall_default,
		0.0, 5000.0 if _pixel() else 100.0)
	if max_fall <= 0.0:
		max_fall = fall_default
	return maxf(up - g * step_delta, -max_fall)

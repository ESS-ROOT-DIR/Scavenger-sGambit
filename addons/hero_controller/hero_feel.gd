extends Resource
## Movement tuning. Distances and speeds are metres and metres per
## second; times are seconds, jump_cut and fall_gravity_scale are
## ratios, and max_slope_degrees is degrees. Dash and crouch tuning
## live on the motor, not here.
##
## Junk cannot poison the derived jump: a NAN height or run
## speed reads the shipped default, height clamps 0..20, a
## junk time_to_apex reads 0.38, and a junk fall scale reads
## 1.6 in max_gap, so gravity/jump_speed/max_gap stay finite.
## pixel_units widens those bands to pixel scale for the 2D
## motor (jump 140 px, run 360 px/s); metre bands stay exact.

## True when tuning is in pixels (the 2D motor), false for
## metres (the 3D motor). Only the junk bands and NAN
## defaults change; legit tuning derives the same either way.
@export var pixel_units := false
@export var run_speed := 6.0
@export var acceleration := 40.0
@export var air_acceleration := 20.0
@export var jump_height := 2.0
@export var time_to_apex := 0.38
## Horizontal speed scale during a jump arc only
## (never a ledge fall). Pair a shorter time_to_apex
## with the matching scale to complete the arc faster
## at the same height and jump distance: apex/1.5
## with scale 1.5. Default 1.0 changes nothing.
@export var jump_air_speed_scale := 1.0
@export var fall_gravity_scale := 1.6
@export var jump_cut := 0.45          ## upward speed kept when jump is released early
@export var coyote_time := 0.10
@export var jump_buffer := 0.12
@export var max_fall_speed := 25.0
@export var max_slope_degrees := 45.0

func _clean(value: float, fallback: float,
		lo: float, hi: float) -> float:
	if is_nan(value):
		return fallback
	return clampf(value, lo, hi)

func _height() -> float:
	if pixel_units:
		return _clean(jump_height, 140.0, 0.0, 2000.0)
	return _clean(jump_height, 2.0, 0.0, 20.0)

func _apex() -> float:
	# Zero/negative/non-finite apex is junk, not tuning: it
	# would divide by zero or flip gravity's sign.
	if not is_finite(time_to_apex) or time_to_apex <= 0.0:
		return 0.38
	return minf(time_to_apex, 2.0)

func gravity() -> float:
	return 2.0 * _height() / (_apex() * _apex())

func jump_speed() -> float:
	return 2.0 * _height() / _apex()

## Sanitized jump air scale: junk reads 1.0, the
## rest clamps to a sane band.
func jump_air_scale() -> float:
	if not is_finite(jump_air_speed_scale) \
			or jump_air_speed_scale <= 0.0:
		return 1.0
	return clampf(jump_air_speed_scale, 0.25, 4.0)

## Flat-ground reach of a full jump. Level generators should stay under this.
func max_gap() -> float:
	if _height() <= 0.0:
		return 0.0
	var fall := fall_gravity_scale
	if is_nan(fall) or fall <= 0.0:
		fall = 1.6
	fall = minf(fall, 10.0)
	var fall_time := sqrt(2.0 * _height() / (gravity() * fall))
	var run := _clean(run_speed, 360.0, 0.0, 5000.0) \
		if pixel_units else _clean(run_speed, 6.0, 0.0, 50.0)
	return run * jump_air_scale() \
		* (_apex() + fall_time)

@export_group("Climbing")
@export var climb_speed := 3.0
@export var mantle_speed := 8.0

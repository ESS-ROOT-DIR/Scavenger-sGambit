extends Resource
## Movement tuning. Distances and speeds are metres and metres per
## second; times are seconds, jump_cut and fall_gravity_scale are
## ratios, and max_slope_degrees is degrees. Dash and crouch tuning
## live on the motor, not here.

@export var run_speed := 6.0
@export var acceleration := 40.0
@export var air_acceleration := 20.0
@export var jump_height := 2.0
@export var time_to_apex := 0.38
@export var fall_gravity_scale := 1.6
@export var jump_cut := 0.45          ## upward speed kept when jump is released early
@export var coyote_time := 0.10
@export var jump_buffer := 0.12
@export var max_fall_speed := 25.0
@export var max_slope_degrees := 45.0

func gravity() -> float:
	return 2.0 * jump_height / (time_to_apex * time_to_apex)

func jump_speed() -> float:
	return 2.0 * jump_height / time_to_apex

## Flat-ground reach of a full jump. Level generators should stay under this.
func max_gap() -> float:
	var fall_time := sqrt(2.0 * jump_height / (gravity() * fall_gravity_scale))
	return run_speed * (time_to_apex + fall_time)

@export_group("Climbing")
@export var climb_speed := 3.0
@export var mantle_speed := 8.0

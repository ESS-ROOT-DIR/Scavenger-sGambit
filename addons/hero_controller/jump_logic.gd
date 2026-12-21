extends RefCounted
## Jump rules shared by the 2D and 3D motors. "Up" is positive here.

signal jumped
signal landed

var feel: Resource
var _coyote := 0.0
var _buffer := 0.0
var _was_on_floor := true
var _rising := false

func _init(p_feel: Resource) -> void:
	feel = p_feel

func press() -> void:
	_buffer = feel.jump_buffer

## Spawn-clean: no buffered/coyote jump rides a
## respawn or act transition into the next life.
func reset() -> void:
	_coyote = 0.0
	_buffer = 0.0
	_was_on_floor = false
	_rising = false

func release(up_speed: float) -> float:
	if _rising and up_speed > 0.0:
		_rising = false
		return up_speed * feel.jump_cut
	return up_speed

func step(up_speed: float, on_floor: bool, delta: float) -> float:
	if on_floor and not _was_on_floor:
		landed.emit()
	_was_on_floor = on_floor
	_coyote = feel.coyote_time if on_floor else maxf(_coyote - delta, 0.0)
	if _buffer > 0.0 and _coyote > 0.0:
		_buffer = 0.0
		_coyote = 0.0
		_rising = true
		jumped.emit()
		up_speed = feel.jump_speed()
	_buffer = maxf(_buffer - delta, 0.0)
	if on_floor and not _rising:
		return 0.0
	var g: float = feel.gravity()
	if up_speed <= 0.0:
		_rising = false
		g *= feel.fall_gravity_scale
	return maxf(up_speed - g * delta, -feel.max_fall_speed)

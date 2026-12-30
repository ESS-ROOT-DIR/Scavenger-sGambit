extends CharacterBody2D
## The 2D sibling of the 3D motor. Drive it with move_input, press_jump() and
## release_jump(). Skins listen to the signals. It shares the JumpLogic with
## the 3D motor, so coyote time, jump buffering, and the variable jump feel
## the same; only the tuning differs. Units are pixels, up is -Y.
##
## Junk cannot poison or void the velocity: run/acceleration/
## slope read through guarded clamps (NAN reads the shipped
## default for the feel's units), a null/impostor feel drives
## on shipped pixel defaults, speed_scale/move_input/delta/
## velocity/facing junk reads inert or default, and junk
## abilities never unlock.

signal jumped
signal landed

const JumpLogic := preload("res://addons/hero_controller/jump_logic.gd")
const HeroFeel := preload("res://addons/hero_controller/hero_feel.gd")

@export var feel: Resource
@export var abilities: Resource   ## abilities.gd; none means everything is allowed
var speed_scale := 1.0   ## the skill tree multiplies run speed through this
var move_input := Vector2.ZERO   ## x = right, y is unused on a side view
var facing := 1.0        ## 1 = right, -1 = left
var _jump: RefCounted
var _default_feel: Resource

## The feel actually driven on: a null/impostor feel (no
## numeric run_speed) drives on shipped pixel defaults.
func _effective_feel() -> Resource:
	if feel != null and typeof(feel.get("run_speed")) \
			in [TYPE_INT, TYPE_FLOAT]:
		return feel
	if _default_feel == null:
		_default_feel = HeroFeel.new()
		_default_feel.pixel_units = true
		_default_feel.run_speed = 360.0
		_default_feel.acceleration = 2400.0
		_default_feel.air_acceleration = 1200.0
		_default_feel.jump_height = 140.0
		_default_feel.max_fall_speed = 900.0
	return _default_feel

func _pixel() -> bool:
	return _effective_feel().get("pixel_units") == true

func _clean(value: float, fallback: float,
		lo: float, hi: float) -> float:
	if is_nan(value):
		return fallback
	return clampf(value, lo, hi)

## Guarded feel read: a missing or junk property and NAN read
## the shipped default for the feel's units.
func _feel_num(prop: String, pixel_default: float,
		metre_default: float, pixel_hi: float,
		metre_hi: float) -> float:
	var raw: Variant = _effective_feel().get(prop)
	if typeof(raw) not in [TYPE_INT, TYPE_FLOAT] \
			or is_nan(float(raw)):
		return pixel_default if _pixel() else metre_default
	return clampf(float(raw), 0.0,
		pixel_hi if _pixel() else metre_hi)

func _ensure_jump() -> void:
	if _jump != null:
		return
	_jump = JumpLogic.new(_effective_feel())
	_jump.jumped.connect(jumped.emit)
	_jump.landed.connect(landed.emit)

func _ready() -> void:
	_ensure_jump()
	floor_max_angle = deg_to_rad(
		_feel_num("max_slope_degrees", 45.0, 45.0, 90.0, 90.0))

func press_jump() -> void:
	if _can("can_jump"):
		_ensure_jump()
		_jump.press()

func release_jump() -> void:
	_ensure_jump()
	# JumpLogic counts up as positive; in 2D up is -Y, so flip both ways.
	velocity.y = -_jump.release(-velocity.y)

func _physics_process(delta: float) -> void:
	_ensure_jump()
	# NAN delta is inert; negative never rewinds movement.
	var step_delta := 0.0 if is_nan(delta) \
		else clampf(delta, 0.0, 1.0)
	velocity = Vector2(
		_clean(velocity.x, 0.0, -5000.0, 5000.0),
		_clean(velocity.y, 0.0, -5000.0, 5000.0))
	var wish := _clean(move_input.x, 0.0, -4.0, 4.0)
	if not _can("can_move"):
		wish = 0.0
	if absf(wish) > 0.2:
		facing = signf(wish)
	elif not is_finite(facing) or facing == 0.0:
		facing = 1.0
	else:
		facing = signf(facing)
	var accel: float = _feel_num("acceleration",
		2400.0, 40.0, 20000.0, 500.0) if is_on_floor() else \
		_feel_num("air_acceleration", 1200.0, 20.0, 20000.0, 500.0)
	var flat := move_toward(velocity.x,
		wish * _feel_num("run_speed", 360.0, 6.0, 5000.0, 50.0)
		* _clean(speed_scale, 1.0, 0.0, 4.0), accel * step_delta)
	velocity = Vector2(flat,
		-_jump.step(-velocity.y, is_on_floor(), step_delta))
	move_and_slide()

func _can(what: String) -> bool:
	# Only a real true unlocks; junk never grants an ability.
	return abilities == null or abilities.get(what) == true

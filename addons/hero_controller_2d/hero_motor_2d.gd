extends CharacterBody2D
## The 2D sibling of the 3D motor. Drive it with move_input, press_jump() and
## release_jump(). Skins listen to the signals. It shares the JumpLogic with
## the 3D motor, so coyote time, jump buffering, and the variable jump feel
## the same; only the tuning differs. Units are pixels, up is -Y.

signal jumped
signal landed

const JumpLogic := preload("res://addons/hero_controller/jump_logic.gd")

@export var feel: Resource
@export var abilities: Resource   ## abilities.gd; none means everything is allowed
var speed_scale := 1.0   ## the skill tree multiplies run speed through this
var move_input := Vector2.ZERO   ## x = right, y is unused on a side view
var facing := 1.0        ## 1 = right, -1 = left
var _jump: RefCounted

func _ready() -> void:
	_jump = JumpLogic.new(feel)
	_jump.jumped.connect(jumped.emit)
	_jump.landed.connect(landed.emit)
	floor_max_angle = deg_to_rad(feel.max_slope_degrees)

func press_jump() -> void:
	if _can("can_jump"):
		_jump.press()

func release_jump() -> void:
	# JumpLogic counts up as positive; in 2D up is -Y, so flip both ways.
	velocity.y = -_jump.release(-velocity.y)

func _physics_process(delta: float) -> void:
	var wish := move_input.x
	if not _can("can_move"):
		wish = 0.0
	if absf(wish) > 0.2:
		facing = signf(wish)
	var accel: float = feel.acceleration if is_on_floor() else feel.air_acceleration
	var flat := move_toward(velocity.x, wish * feel.run_speed * speed_scale, accel * delta)
	velocity = Vector2(flat, -_jump.step(-velocity.y, is_on_floor(), delta))
	move_and_slide()

func _can(what: String) -> bool:
	return abilities == null or abilities.get(what)

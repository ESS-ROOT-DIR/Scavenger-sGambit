extends Camera2D
## Follow the target smoothly and look ahead in the direction it
## moves. The facing fallback only runs when the target has no
## velocity property at all, so a body with velocity never uses it.
## Stay inside the limits rect when one is set; an empty limits rect
## means no limits, and a limits rect smaller than the viewport on
## an axis does not clamp that axis. The look-ahead eases in, so
## the camera does not snap when the hero turns around.

@export var target: Node2D
@export var follow_speed := 8.0
@export var look_ahead := 80.0   ## pixels ahead of the target
@export var limits := Rect2()    ## empty means no limits
var _look := 0.0

func _ready() -> void:
	make_current()
	if target:
		global_position = target.global_position

func _process(delta: float) -> void:
	if target == null:
		return
	var dir := 0.0
	if target.get("velocity") != null:
		dir = signf(target.velocity.x)
	elif target.get("facing") != null:
		dir = float(target.facing)
	_look = lerp(_look, dir * look_ahead, 1.0 - exp(-4.0 * delta))
	var goal := target.global_position + Vector2(_look, 0)
	global_position = global_position.lerp(goal, 1.0 - exp(-follow_speed * delta))
	_clamp_to_limits()

func _clamp_to_limits() -> void:
	if limits.size == Vector2.ZERO:
		return
	var half := get_viewport_rect().size * 0.5 / zoom
	if limits.size.x > half.x * 2.0:
		global_position.x = clampf(global_position.x, limits.position.x + half.x, limits.end.x - half.x)
	if limits.size.y > half.y * 2.0:
		global_position.y = clampf(global_position.y, limits.position.y + half.y, limits.end.y - half.y)

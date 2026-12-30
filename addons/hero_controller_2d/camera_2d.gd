extends Camera2D
## Follow the target smoothly and look ahead in the direction it
## moves. The facing fallback only runs when the target has no
## velocity property at all, so a body with velocity never uses it.
## Stay inside the limits rect when one is set; an empty limits rect
## means no limits, and a limits rect smaller than the viewport on
## an axis does not clamp that axis. The look-ahead eases in, so
## the camera does not snap when the hero turns around.
##
## Junk cannot poison the camera: follow/look-ahead NAN reads
## the shipped default and both clamp, NAN/negative delta is
## inert, velocity/facing junk reads sign only or nothing, a
## junk limits axis is skipped instead of unclamping, and a
## NAN/zero zoom reads 1 for the clamp math.

@export var target: Node2D
@export var follow_speed := 8.0
@export var look_ahead := 80.0   ## pixels ahead of the target
@export var limits := Rect2()    ## empty means no limits
var _look := 0.0

func _clean(value: float, fallback: float,
		lo: float, hi: float) -> float:
	if is_nan(value):
		return fallback
	return clampf(value, lo, hi)

## A position with junk components repaired: NAN reads the
## fallback component, INF clamps to a finite far plane.
func _finite_vec(v: Vector2, fallback: Vector2) -> Vector2:
	return Vector2(
		_clean(v.x, fallback.x, -1000000.0, 1000000.0),
		_clean(v.y, fallback.y, -1000000.0, 1000000.0))

func _ready() -> void:
	make_current()
	if is_instance_valid(target):
		global_position = _finite_vec(
			target.global_position, global_position)

## Look direction as a sign only: junk velocity/facing types
## and NAN read no direction, magnitude never leaks in.
func _dir() -> float:
	var vel: Variant = target.get("velocity")
	if typeof(vel) == TYPE_VECTOR2:
		return signf(_clean(vel.x, 0.0, -1.0, 1.0))
	var facing: Variant = target.get("facing")
	if typeof(facing) in [TYPE_INT, TYPE_FLOAT]:
		return signf(_clean(float(facing), 0.0, -1.0, 1.0))
	return 0.0

func _process(delta: float) -> void:
	if not is_instance_valid(target):
		return
	# NAN delta is inert; negative never rewinds the follow.
	var step := 0.0 if is_nan(delta) else clampf(delta, 0.0, 1.0)
	if not is_finite(_look):
		_look = 0.0
	var ahead := _clean(look_ahead, 80.0, -2000.0, 2000.0)
	_look = lerp(_look, _dir() * ahead, 1.0 - exp(-4.0 * step))
	var goal := _finite_vec(target.global_position,
		global_position) + Vector2(_look, 0)
	global_position = _finite_vec(global_position, goal).lerp(
		goal, 1.0 - exp(-_clean(follow_speed, 8.0, 0.0, 60.0)
			* step))
	_clamp_to_limits()

func _zoom_axis(z: float) -> float:
	if is_nan(z) or z == 0.0:
		return 1.0
	return clampf(absf(z), 0.01, 100.0)

func _clamp_to_limits() -> void:
	if not is_inside_tree() or limits.size == Vector2.ZERO:
		return
	var half := get_viewport_rect().size * 0.5 / Vector2(
		_zoom_axis(zoom.x), _zoom_axis(zoom.y))
	# A junk limits axis is skipped; the other axis still clamps.
	if is_finite(limits.position.x) and is_finite(limits.size.x) 			and limits.size.x > half.x * 2.0:
		global_position.x = clampf(
			_clean(global_position.x,
				limits.position.x + limits.size.x * 0.5,
				-1000000.0, 1000000.0),
			limits.position.x + half.x,
			limits.end.x - half.x)
	if is_finite(limits.position.y) and is_finite(limits.size.y) 			and limits.size.y > half.y * 2.0:
		global_position.y = clampf(
			_clean(global_position.y,
				limits.position.y + limits.size.y * 0.5,
				-1000000.0, 1000000.0),
			limits.position.y + half.y,
			limits.end.y - half.y)

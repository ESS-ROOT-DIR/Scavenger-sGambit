extends Node
## Path provider for a motor body. The Brain asks it where to steer;
## it never drives the motor itself, so abilities still apply.

@export var grid: Resource
var path := PackedVector3Array()
var _target := Vector3.INF
## Repath throttle (Act 2 lag hunt): needs_update fires when
## the target moved 1 m, and a moving foe's intercept point
## moves that every few frames, so every Brain repathed near
## constantly; a failed route (empty path) repathed EVERY
## frame. One A* on steep country was ~12 ms. Paths now
## refresh at most every ~0.3 s (staggered per body so a room
## of Brains never repaths on one frame), and a failed route
## backs off 1 s unless the target moved 4 m. Steering on a
## slightly stale path or straight at the target meanwhile is
## what the Brain's progress monitor already handles.
var _last_path_msec := -100000
var _failed_target := Vector3.INF
var _failed_msec := -100000

func _repath_interval_msec() -> int:
	return 250 + int(abs(get_instance_id()) % 150)

func update_path(from: Vector3, to: Vector3) -> void:
	if grid == null:
		return
	_target = to
	_last_path_msec = Time.get_ticks_msec()
	path = grid.find_path(from, to)
	if path.is_empty():
		_failed_target = to
		_failed_msec = _last_path_msec
	else:
		_failed_target = Vector3.INF

func needs_update(to: Vector3) -> bool:
	return path.is_empty() or _target.distance_to(to) > 1.0

func has_path() -> bool:
	return not path.is_empty()

## Metres of path left from `from`, through every waypoint to the
## target. INF with no path. This is the distance a detour around
## a wall actually shrinks; the straight-line distance grows for
## most of the detour, so progress judged on it calls a working
## route unreachable.
func remaining_length(from: Vector3) -> float:
	if path.is_empty():
		return INF
	var total := Vector2(path[0].x - from.x, path[0].z - from.z).length()
	for i in range(1, path.size()):
		total += Vector2(path[i].x - path[i - 1].x, path[i].z - path[i - 1].z).length()
	return total

## Next waypoint, or the real target when the direct line is clear.
func steer_point(from: Vector3, to: Vector3) -> Vector3:
	if grid == null:
		return to
	if not grid.line_blocked(from, to):
		path.clear()
		_failed_target = Vector3.INF
		return to
	if needs_update(to):
		var now := Time.get_ticks_msec()
		var failed_recently := path.is_empty() \
			and now - _failed_msec < 1000 \
			and _failed_target.distance_to(to) <= 4.0
		var throttled := now - _last_path_msec \
			< _repath_interval_msec()
		if not failed_recently and not throttled:
			update_path(from, to)
	if path.is_empty():
		return to
	while not path.is_empty() and Vector2(path[0].x - from.x, path[0].z - from.z).length() < 0.6:
		path.remove_at(0)
	return path[0] if not path.is_empty() else to

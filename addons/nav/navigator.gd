extends Node
## Path provider for a motor body. The Brain asks it where to steer;
## it never drives the motor itself, so abilities still apply.

@export var grid: Resource
var path := PackedVector3Array()
var _target := Vector3.INF

func update_path(from: Vector3, to: Vector3) -> void:
	if grid == null:
		return
	_target = to
	path = grid.find_path(from, to)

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
		return to
	if needs_update(to):
		update_path(from, to)
	if path.is_empty():
		return to
	while not path.is_empty() and Vector2(path[0].x - from.x, path[0].z - from.z).length() < 0.6:
		path.remove_at(0)
	return path[0] if not path.is_empty() else to

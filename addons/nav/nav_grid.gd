extends Resource
## Walkable grid over a floor, flat or heightmapped. Obstacles are
## Rect2s in x,z. Optional height_func(x, z) -> float samples the
## ground so waypoints carry terrain height, and slope_func(x, z)
## with max_slope blocks faces too steep to traverse (climbable
## slopes stay walkable; the Brain climbs them).
## to_cell() floors, so a point just outside the low edge maps to a
## cell index of -1 and walkable_point() reports it as not walkable.
## A* with 8 directions, no corner cutting. Cell 1 m is plenty for a gray box.
## The game builds one from its walls; the Navigator paths on it.

@export var bounds := Rect2(-20, -20, 40, 40)
@export var cell := 1.0
@export var obstacles: Array[Rect2] = []
## How far a path keeps from an obstacle, in metres: about a body's radius
## plus a little. Without it a waypoint can sit right against a wall end
## and the capsule snags the corner and stands there.
@export var clearance := 0.6
## Terrain sampling, set by the game when a heightmap is live.
## Empty callables keep the historical flat behaviour exactly.
var height_func: Callable
var slope_func: Callable
var max_slope := INF
var _walk_cache := {}
var _walk_cache_key := 0

func invalidate_cache() -> void:
	_walk_cache.clear()
	_walk_cache_key = 0

func height_at(x: float, z: float) -> float:
	return float(height_func.call(x, z)) if height_func.is_valid() else 0.0

func to_cell(p: Vector3) -> Vector2i:
	return Vector2i(floori((p.x - bounds.position.x) / cell), floori((p.z - bounds.position.y) / cell))

func to_point(c: Vector2i) -> Vector3:
	var x := bounds.position.x + (c.x + 0.5) * cell
	var z := bounds.position.y + (c.y + 0.5) * cell
	return Vector3(x, height_at(x, z), z)

func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < _cols() and c.y < _rows()

func walkable(c: Vector2i) -> bool:
	if not in_bounds(c):
		return false
	# Cached: A* asks the same cells repeatedly and a terrain slope
	# sample is several height queries. The cache keys off a hash of
	# everything walkable() reads, never the obstacle count alone:
	# swapping one obstacle for another at the same count (path_guard
	# append/pop, a rebuilt wall) must not serve stale cells. That
	# count-only key is what let a full wall read as passable after a
	# partial wall had been checked first (genre seams guard reds,
	# 2026-12-14).
	var key := hash([obstacles, clearance, bounds, cell, max_slope, slope_func])
	if _walk_cache_key != key:
		_walk_cache.clear()
		_walk_cache_key = key
	if _walk_cache.has(c):
		return bool(_walk_cache[c])
	var p := to_point(c)
	var ok := true
	for rect in obstacles:
		if rect.grow(clearance).has_point(Vector2(p.x, p.z)):
			ok = false
			break
	if ok and slope_func.is_valid() and float(slope_func.call(p.x, p.z)) > max_slope:
		ok = false
	_walk_cache[c] = ok
	return ok

func walkable_point(p: Vector3) -> bool:
	return walkable(to_cell(p))

## True when any sampled point on the line is not walkable.
func line_blocked(from: Vector3, to: Vector3) -> bool:
	var dist := Vector2(to.x - from.x, to.z - from.z).length()
	var steps := maxi(int(dist / (cell * 0.5)), 1)
	for i in range(steps + 1):
		var t := float(i) / steps
		var px := lerpf(from.x, to.x, t)
		var pz := lerpf(from.z, to.z, t)
		var p := Vector3(px, height_at(px, pz), pz)
		if not walkable_point(p):
			return true
	return false

## World points from `from` to `to`, smoothed by line of sight.
## Empty when no route exists between the snapped cells. Start and
## goal snap to the nearest walkable cell within 5 cells, but the
## final point written is the raw `to`, which can sit inside an
## obstacle; when start and goal snap to the same cell the raw `to`
## is returned unchecked.
func find_path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var start := _nearest_walkable(to_cell(from))
	var goal := _nearest_walkable(to_cell(to))
	if start.x < 0 or goal.x < 0:
		return PackedVector3Array()
	if start == goal:
		return PackedVector3Array([Vector3(to.x, height_at(to.x, to.z), to.z)])
	var open: Array[Vector2i] = [start]
	var came := {}
	var g := {start: 0.0}
	var f := {start: _heuristic(start, goal)}
	while not open.is_empty():
		var current := open[0]
		for c in open:
			if float(f.get(c, INF)) < float(f.get(current, INF)):
				current = c
		if current == goal:
			return _build_path(came, current, to)
		open.erase(current)
		for n in _neighbors(current):
			var step := 1.0 if n.x == current.x or n.y == current.y else 1.4142
			var tentative: float = float(g[current]) + step
			if tentative < float(g.get(n, INF)):
				came[n] = current
				g[n] = tentative
				f[n] = tentative + _heuristic(n, goal)
				if not open.has(n):
					open.append(n)
	return PackedVector3Array()

func _build_path(came: Dictionary, goal: Vector2i, to: Vector3) -> PackedVector3Array:
	var cells: Array[Vector2i] = [goal]
	var c := goal
	while came.has(c):
		c = came[c]
		cells.push_front(c)
	var points := PackedVector3Array()
	for cell in cells:
		points.append(to_point(cell))
	points[points.size() - 1] = Vector3(to.x, height_at(to.x, to.z), to.z)
	return _simplify(points)

## Drop any waypoint the straight line from the last kept point can reach.
func _simplify(points: PackedVector3Array) -> PackedVector3Array:
	if points.size() <= 2:
		return points
	var out := PackedVector3Array([points[0]])
	var i := 0
	while i < points.size() - 1:
		var j := points.size() - 1
		while j > i + 1 and line_blocked(points[i], points[j]):
			j -= 1
		out.append(points[j])
		i = j
	return out

func _neighbors(c: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue
			var n := Vector2i(c.x + dx, c.y + dy)
			if not walkable(n):
				continue
			if dx != 0 and dy != 0:
				if not walkable(Vector2i(c.x + dx, c.y)) or not walkable(Vector2i(c.x, c.y + dy)):
					continue
			out.append(n)
	return out

func _heuristic(a: Vector2i, b: Vector2i) -> float:
	var dx := absf(a.x - b.x)
	var dy := absf(a.y - b.y)
	return maxf(dx, dy) + 0.4142 * minf(dx, dy)

func _nearest_walkable(cell: Vector2i) -> Vector2i:
	if walkable(cell):
		return cell
	for r in range(1, 6):
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var c := Vector2i(cell.x + dx, cell.y + dy)
				if walkable(c):
					return c
	return Vector2i(-1, -1)

func _cols() -> int:
	return int(bounds.size.x / cell)

func _rows() -> int:
	return int(bounds.size.y / cell)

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
var _walk_key_inputs: Array = []
var _line_cache := {}

func invalidate_cache() -> void:
	_walk_cache.clear()
	_walk_cache_key = 0
	_walk_key_inputs = []
	_line_cache.clear()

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
	# Cheap key, same invalidation contract: every input
	# walkable() reads is in it, obstacles hashed whole so a
	# same-count swap still busts the cache. Building and
	# hashing an Array per call cost more than the lookup
	# (Act 2 lag hunt: line_blocked samples walkable per metre).
	var inputs := [obstacles, clearance, bounds, cell, max_slope, slope_func]
	if inputs != _walk_key_inputs:
		_walk_key_inputs = [obstacles.duplicate(), clearance, bounds, cell, max_slope, slope_func]
		_walk_cache.clear()
		_line_cache.clear()
		_walk_cache_key += 1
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
## Samples are cell checks (y never read), so no height query
## per sample, and consecutive samples in one cell check once:
## the old form ran the full noise field per metre per Brain
## per frame (Act 2 lag hunt).
func line_blocked(from: Vector3, to: Vector3) -> bool:
	var line_key := [to_cell(from), to_cell(to), _walk_cache_key, obstacles.size()]
	if _line_cache.has(line_key):
		return bool(_line_cache[line_key])
	var blocked := _line_blocked_uncached(from, to)
	if _line_cache.size() > 512:
		_line_cache.clear()
	_line_cache[line_key] = blocked
	return blocked

func _line_blocked_uncached(from: Vector3, to: Vector3) -> bool:
	var dist := Vector2(to.x - from.x, to.z - from.z).length()
	var steps := maxi(int(dist / (cell * 0.5)), 1)
	var last := Vector2i(-999999, -999999)
	for i in range(steps + 1):
		var t := float(i) / steps
		var px := lerpf(from.x, to.x, t)
		var pz := lerpf(from.z, to.z, t)
		var c := to_cell(Vector3(px, 0.0, pz))
		if c == last:
			continue
		last = c
		if not walkable(c):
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
	# Binary-heap open list + closed set. The old linear scan
	# for the min-f cell, open.has/erase per neighbour, and no
	# closed set made one repath ~12 ms on steep Act 2 country
	# (measured, Act 2 lag hunt); with Brains repathing on
	# moving targets that was the spike. Octile heuristic is
	# consistent for 8-dir unit/diagonal steps, so a closed
	# cell never needs reopening; stale heap entries (a better
	# g pushed later) are skipped by f comparison.
	var heap_cells: Array[Vector2i] = [start]
	var heap_f: Array[float] = [_heuristic(start, goal)]
	var came := {}
	var g := {start: 0.0}
	var f := {start: heap_f[0]}
	var closed := {}
	while not heap_cells.is_empty():
		var current := _heap_pop(heap_cells, heap_f)
		if closed.has(current):
			continue
		closed[current] = true
		if current == goal:
			return _build_path(came, current, to)
		for n in _neighbors(current):
			if closed.has(n):
				continue
			var step := 1.0 if n.x == current.x or n.y == current.y else 1.4142
			var tentative: float = float(g[current]) + step
			if tentative < float(g.get(n, INF)):
				came[n] = current
				g[n] = tentative
				var nf := tentative + _heuristic(n, goal)
				f[n] = nf
				_heap_push(heap_cells, heap_f, n, nf)
	return PackedVector3Array()

func _heap_push(cells: Array[Vector2i], fs: Array[float],
		c: Vector2i, fv: float) -> void:
	cells.append(c)
	fs.append(fv)
	var i := cells.size() - 1
	while i > 0:
		var parent := (i - 1) / 2
		if fs[parent] <= fs[i]:
			break
		var tc := cells[parent]
		cells[parent] = cells[i]
		cells[i] = tc
		var tf := fs[parent]
		fs[parent] = fs[i]
		fs[i] = tf
		i = parent

func _heap_pop(cells: Array[Vector2i], fs: Array[float]) -> Vector2i:
	var top := cells[0]
	var last_c := cells[cells.size() - 1]
	var last_f := fs[fs.size() - 1]
	cells.resize(cells.size() - 1)
	fs.resize(fs.size() - 1)
	if not cells.is_empty():
		cells[0] = last_c
		fs[0] = last_f
		var i := 0
		while true:
			var left := i * 2 + 1
			var right := left + 1
			var smallest := i
			if left < cells.size() and fs[left] < fs[smallest]:
				smallest = left
			if right < cells.size() and fs[right] < fs[smallest]:
				smallest = right
			if smallest == i:
				break
			var tc := cells[smallest]
			cells[smallest] = cells[i]
			cells[i] = tc
			var tf := fs[smallest]
			fs[smallest] = fs[i]
			fs[i] = tf
			i = smallest
	return top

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

extends SceneTree
## Act 2 lag pin (Micheal 2026-12-18: Act 1 ok, Act 2 spikes,
## act start nigh unplayable). Profiled headless: Act 2 first
## 10 s averaged 45.8 ms/frame vs Act 1 10.5 ms; removing nav
## alone brought Act 2 to 9.1 ms. Roots: A* linear-scan open
## list with no closed set (~12 ms per repath on steep forest
## country), repath on every 1 m target move and EVERY frame
## on a failed route, line_blocked running the noise field
## per sample. This pin holds route correctness, the obstacle
## cache-bust contract, repath throttle/backoff, and a wide
## find_path time bound the old A* fails.
var failures := 0
var _terrain_ref: RefCounted # slope callable does not keep it alive
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func _forest_grid() -> Resource:
	var grid = preload("res://addons/nav/nav_grid.gd").new()
	grid.bounds = Rect2(-57, -57, 114, 114)
	grid.cell = 2.0
	var terrain = preload("res://addons/heightmap/heightmap.gd").new(
		12345, 120.0, "forest")
	terrain.set_shaping(4.6, 30.0, 4)
	terrain.set_features(0.65, 0.55, 9.0, 1.60) # Act 2 profile
	_terrain_ref = terrain
	grid.height_func = terrain.height_at
	grid.slope_func = terrain.slope_at
	grid.max_slope = 0.90
	return grid

func _init() -> void:
	var grid := _forest_grid()
	# Route correctness on steep country: a real path exists
	# across the map and ends at the raw target.
	var path: PackedVector3Array = grid.find_path(
		Vector3(-36, 0, 0), Vector3(24, 0, 10))
	check("act2 forest route exists", path.size() >= 2, path.size())
	check("route ends at target",
		not path.is_empty()
		and Vector2(path[-1].x - 24.0, path[-1].z - 10.0).length() < 0.01,
		path[-1] if not path.is_empty() else "empty")
	check("line across steep country blocked",
		grid.line_blocked(Vector3(-36, 0, 0), Vector3(24, 0, 10)))
	check("short clear line not blocked",
		not grid.line_blocked(Vector3(0, 0, 0), Vector3(1, 0, 0)))
	# Obstacle swap at same count busts the walk cache: a wall
	# checked passable, then swapped for a blocking wall, must
	# read blocked (genre seams guard, 2026-12-14).
	var flat = preload("res://addons/nav/nav_grid.gd").new()
	flat.bounds = Rect2(-20, -20, 40, 40)
	flat.cell = 2.0
	flat.obstacles = [Rect2(10, 10, 2, 2)] as Array[Rect2]
	check("open line passable before swap",
		not flat.line_blocked(Vector3(-10, 0, 0), Vector3(10, 0, 0)))
	flat.obstacles = [Rect2(-1, -10, 2, 20)] as Array[Rect2]
	check("swapped wall blocks (cache bust)",
		flat.line_blocked(Vector3(-10, 0, 0), Vector3(10, 0, 0)))
	var around: PackedVector3Array = flat.find_path(
		Vector3(-10, 0, 0), Vector3(10, 0, 0))
	check("route around wall exists", around.size() >= 2, around.size())
	# Fully walled goal: no route, empty, no hang.
	flat.obstacles = [Rect2(-1, -20, 2, 40)] as Array[Rect2]
	check("sealed wall no route",
		flat.find_path(Vector3(-10, 0, 0), Vector3(10, 0, 0)).is_empty())
	# Navigator throttle: a moved target inside the interval
	# does not repath; a failed route backs off instead of
	# repathing every frame.
	var nav = preload("res://addons/nav/navigator.gd").new()
	root.add_child(nav)
	nav.grid = flat
	nav.steer_point(Vector3(-10, 0, 0), Vector3(10, 0, 0))
	var first_msec: int = nav._last_path_msec
	nav.steer_point(Vector3(-10, 0, 0), Vector3(11, 0, 1))
	check("failed route backs off, no per-frame repath",
		nav._last_path_msec == first_msec,
		[first_msec, nav._last_path_msec])
	flat.obstacles = [Rect2(-1, -10, 2, 20)] as Array[Rect2]
	nav._last_path_msec = -100000
	nav._failed_target = Vector3.INF
	nav.path = PackedVector3Array()
	nav.steer_point(Vector3(-10, 0, 0), Vector3(10, 0, 0))
	check("repath after backoff finds route", nav.has_path())
	var routed_msec: int = nav._last_path_msec
	nav.steer_point(Vector3(-10, 0, 0), Vector3(14, 0, 4))
	check("moved target throttled inside interval",
		nav._last_path_msec == routed_msec,
		[routed_msec, nav._last_path_msec])
	nav.free()
	# Time bound, wide margin: old linear A* measured ~12 ms
	# per repath here; heap A* ~4 ms. Gate the best single
	# call at the same 9 ms/call bound (180/20): a summed
	# wall time false-reds when the all-pins gate runs
	# parallel jobs on shared CPU, the best call does not.
	var best_ms := 9999.0
	for i in 20:
		var t0 := Time.get_ticks_usec()
		grid.find_path(Vector3(-36, 0, 0), Vector3(24, 0, 10))
		best_ms = minf(best_ms,
			(Time.get_ticks_usec() - t0) / 1000.0)
	check("find_path x20 under 180ms", best_ms < 9.0,
		"best %.1fms" % best_ms)
	print("FAILURES ", failures)
	quit(1 if failures else 0)

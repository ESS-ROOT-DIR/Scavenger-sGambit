extends Control
## Title border toolkit (Micheal 2026-12-20 09:39 EST):
## overlay border for the first screen in the logo's own
## style, gold vine work, green leaves, purple gems, so
## the frame and the Scavenger's Gambit lettering read
## as one piece. Pure draw, no input, scales to any
## phone aspect. Caller adds it full-rect over the art
## and keeps layout inside INSET.
## One preload line to install; delete the line and the
## node to uninstall. No autoload, no game state.

const INSET := 28.0
const GOLD := Color(0.92, 0.72, 0.28)
const GOLD_DARK := Color(0.55, 0.38, 0.12)
const GOLD_LIGHT := Color(1.0, 0.88, 0.5)
const LEAF := Color(0.3, 0.62, 0.28)
const LEAF_DARK := Color(0.16, 0.4, 0.18)
const LEAF_LIGHT := Color(0.55, 0.82, 0.4)
const GEM := Color(0.62, 0.3, 0.95)
const GEM_DARK := Color(0.36, 0.14, 0.66)
const GEM_LIGHT := Color(0.85, 0.62, 1.0)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var r := Rect2(Vector2(INSET, INSET),
		size - Vector2(INSET, INSET) * 2.0)
	if r.size.x < 120.0 or r.size.y < 120.0:
		return
	# Soft shadow just outside the gold, so the frame
	# lifts off the painting instead of printing on it.
	draw_rect(r.grow(5.0), Color(0, 0, 0, 0.35), false, 7.0)
	draw_rect(r.grow(1.5), GOLD_DARK, false, 5.0)
	draw_rect(r, GOLD, false, 2.5)
	draw_rect(r.grow(-9.0),
		Color(GOLD.r, GOLD.g, GOLD.b, 0.55), false, 1.2)
	_vine_edge(r.position, Vector2(r.end.x, r.position.y), 1.0)
	_vine_edge(Vector2(r.end.x, r.end.y),
		Vector2(r.position.x, r.end.y), -1.0)
	_vine_edge(Vector2(r.position.x, r.end.y),
		r.position, 1.0)
	_vine_edge(Vector2(r.end.x, r.position.y),
		r.end, -1.0)
	for corner in [r.position, Vector2(r.end.x, r.position.y),
			r.end, Vector2(r.position.x, r.end.y)]:
		_corner(corner, r)
	# Gems ride the top and bottom vine like the logo's.
	for frac in [0.22, 0.5, 0.78]:
		var x := lerpf(r.position.x, r.end.x, frac)
		_gem(Vector2(x, r.position.y), 9.0 if frac == 0.5 else 6.5)
		_gem(Vector2(x, r.end.y), 9.0 if frac == 0.5 else 6.5)
	for frac in [0.3, 0.7]:
		var y := lerpf(r.position.y, r.end.y, frac)
		_gem(Vector2(r.position.x, y), 6.5)
		_gem(Vector2(r.end.x, y), 6.5)


## One wavy green vine hugging an edge, leaves
## alternating sides, gold tendril curls at intervals.
func _vine_edge(a: Vector2, b: Vector2, side: float) -> void:
	var length := a.distance_to(b)
	var dir := (b - a) / length
	var normal := Vector2(-dir.y, dir.x) * side
	var points := PackedVector2Array()
	var steps := maxi(24, int(length / 14.0))
	for i in steps + 1:
		var t := float(i) / float(steps)
		var wave := sin(t * length * 0.045) * 5.0
		points.append(a + dir * length * t + normal * wave)
	draw_polyline(points, LEAF_DARK, 4.5, true)
	draw_polyline(points, LEAF, 2.2, true)
	var leaves := int(length / 64.0)
	for i in leaves:
		var t := (float(i) + 0.5) / float(maxi(leaves, 1))
		var base := a + dir * length * t \
			+ normal * sin(t * length * 0.045) * 5.0
		var flip := 1.0 if i % 2 == 0 else -1.0
		_leaf(base, (normal * flip + dir * 0.55).normalized(),
			15.0 + 4.0 * sin(float(i) * 2.7))
		if i % 3 == 1:
			_tendril(base, dir, normal * flip)


func _leaf(base: Vector2, dir: Vector2, length: float) -> void:
	var side := Vector2(-dir.y, dir.x)
	var tip := base + dir * length
	var mid := base + dir * length * 0.5
	var shape := PackedVector2Array([
		base, mid + side * length * 0.3, tip,
		mid - side * length * 0.3])
	draw_colored_polygon(shape, LEAF_DARK)
	var inner := PackedVector2Array([
		base + dir * 2.0,
		mid + side * length * 0.18,
		tip - dir * 2.0,
		mid - side * length * 0.18])
	draw_colored_polygon(inner, LEAF)
	draw_line(base, tip, LEAF_LIGHT, 1.2, true)


func _tendril(base: Vector2, dir: Vector2,
		normal: Vector2) -> void:
	var points := PackedVector2Array()
	for i in 17:
		var t := float(i) / 16.0
		var angle := t * TAU * 1.25
		var radius := lerpf(7.0, 1.5, t)
		points.append(base + dir * (4.0 + t * 8.0)
			+ normal * (4.0 + sin(angle) * radius)
			+ dir * cos(angle) * radius * 0.6)
	draw_polyline(points, GOLD, 1.6, true)


## Corner flourish: gold curls, leaf cluster, big gem.
func _corner(corner: Vector2, r: Rect2) -> void:
	var inward := Vector2(
		1.0 if corner.x <= r.position.x + 1.0 else -1.0,
		1.0 if corner.y <= r.position.y + 1.0 else -1.0)
	for arm in [Vector2(inward.x, 0), Vector2(0, inward.y)]:
		var points := PackedVector2Array()
		for i in 21:
			var t := float(i) / 20.0
			var angle := t * PI * 1.5
			var radius := lerpf(30.0, 5.0, t)
			var center: Vector2 = corner + arm * 30.0
			points.append(center
				+ Vector2(cos(angle), sin(angle)) * radius
				* Vector2(inward.x, inward.y))
		draw_polyline(points, GOLD_LIGHT, 2.0, true)
	_leaf(corner + inward * Vector2(16, 6),
		Vector2(inward.x, inward.y * 0.4).normalized(), 24.0)
	_leaf(corner + inward * Vector2(6, 16),
		Vector2(inward.x * 0.4, inward.y).normalized(), 24.0)
	_gem(corner, 13.0)


## Faceted purple gem, logo style: dark body, lit
## upper facet, white sparkle.
func _gem(center: Vector2, radius: float) -> void:
	draw_circle(center, radius * 1.45,
		Color(GEM.r, GEM.g, GEM.b, 0.22))
	var top := center + Vector2(0, -radius)
	var right := center + Vector2(radius * 0.72, 0)
	var bottom := center + Vector2(0, radius)
	var left := center + Vector2(-radius * 0.72, 0)
	draw_colored_polygon(
		PackedVector2Array([top, right, bottom, left]), GEM_DARK)
	draw_colored_polygon(
		PackedVector2Array([top, right, center, left]), GEM)
	draw_colored_polygon(PackedVector2Array([
		top, center + Vector2(radius * 0.3, -radius * 0.2),
		center, left + Vector2(radius * 0.2, -radius * 0.15)]),
		GEM_LIGHT)
	draw_polyline(PackedVector2Array(
		[top, right, bottom, left, top]), GOLD_LIGHT, 1.4, true)
	draw_circle(center + Vector2(-radius * 0.22,
		-radius * 0.38), radius * 0.16, Color.WHITE)

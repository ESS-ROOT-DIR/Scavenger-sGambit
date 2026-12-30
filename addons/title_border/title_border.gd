class_name TitleBorderToolkit
extends Control
## Title border: overlay frame for a first screen,
## gold vine work, green leaves, purple gems by
## default. Pure draw, no input, scales to any
## aspect. Caller adds it full-rect over the art,
## keeps layout inside inset, and may recolor the
## palette vars to match its own logo.
## Install: one preload line; delete the line and
## the node to uninstall. No game state.
##
## Junk is inert, never a draw warning: NAN inset
## reads shipped 28, inset clamps inside the
## rect, NAN palette channels read shipped and
## palette channels clamp 0..1, in _draw.
## Round 142: vars are Variant so sanitize sees
## the junk before engine conversion (bool inset
## read 1.0, junk palette name went black with an
## engine error); junk inset reads shipped, named
## palette colors land, junk palette shipped.
## Round 181: string/container inset lands and
## array/dict/wrapped palette colors land; bool
## is not a number, junk inset/palette shipped.

var inset: Variant = 28.0
var gold: Variant = Color(0.92, 0.72, 0.28)
var gold_dark: Variant = Color(0.55, 0.38, 0.12)
var gold_light: Variant = Color(1.0, 0.88, 0.5)
var leaf: Variant = Color(0.3, 0.62, 0.28)
var leaf_dark: Variant = Color(0.16, 0.4, 0.18)
var leaf_light: Variant = Color(0.55, 0.82, 0.4)
var gem: Variant = Color(0.62, 0.3, 0.95)
var gem_dark: Variant = Color(0.36, 0.14, 0.66)
var gem_light: Variant = Color(0.85, 0.62, 1.0)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


static func _key_name(k: Variant) -> String:
	if typeof(k) in [TYPE_STRING, TYPE_STRING_NAME]:
		return String(k).strip_edges().to_lower()
	return ""


static func _has_key(d: Dictionary, key: String) -> bool:
	if d.has(key):
		return true
	for k in d:
		if _key_name(k) == key:
			return true
	return false


## Exact key first, then padded/cased twins: an exact
## key never loses to its padded twin.
static func _fetch(d: Dictionary, key: String,
		fallback: Variant = null) -> Variant:
	if d.has(key):
		return d[key]
	for k in d:
		if _key_name(k) == key:
			return d[k]
	return fallback


## String/container numerics land; bool is not a
## number, junk reads NAN.
static func _numv(v: Variant) -> float:
	if typeof(v) == TYPE_BOOL:
		return NAN
	if typeof(v) == TYPE_INT:
		return float(v)
	if typeof(v) == TYPE_FLOAT:
		return v
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var s := String(v).strip_edges()
		if s.is_valid_float():
			return s.to_float()
		return NAN
	if v is PackedFloat64Array \
			or v is PackedFloat32Array \
			or v is PackedInt64Array \
			or v is PackedInt32Array:
		return _numv(Array(v))
	if v is Array and v.size() == 1:
		return _numv(v[0])
	if v is Dictionary:
		for key in ["value", "count", "n", "amount",
				"size", "px", "width", "height",
				"inset", "gutter", "grabber",
				"corner", "margin", "track_margin"]:
			if _has_key(v, key):
				return _numv(_fetch(v, key))
	return NAN


static func _chan(v: float, fb: float) -> float:
	return clampf(v, 0.0, 1.0) if is_finite(v) else fb


## Color passes (junk channel reads shipped, rest
## clamp); named/hex/comma strings, channel arrays,
## r/g/b/a dicts, and wrapped shapes land; junk
## reads shipped.
static func _colorv(raw: Variant,
		fallback: Color) -> Color:
	if raw is Color:
		var c: Color = raw
		return Color(_chan(c.r, fallback.r),
			_chan(c.g, fallback.g),
			_chan(c.b, fallback.b),
			_chan(c.a, fallback.a))
	if typeof(raw) in [TYPE_STRING, TYPE_STRING_NAME]:
		var s := String(raw).strip_edges()
		if "," in s:
			var parts := s.trim_prefix("(") \
				.trim_suffix(")").split(",")
			if parts.size() in [3, 4]:
				return _colorv(Array(parts), fallback)
			return fallback
		return Color.from_string(s, fallback)
	if raw is PackedFloat64Array \
			or raw is PackedFloat32Array \
			or raw is PackedInt64Array \
			or raw is PackedInt32Array:
		return _colorv(Array(raw), fallback)
	if raw is Array:
		if raw.size() == 1:
			return _colorv(raw[0], fallback)
		if raw.size() in [3, 4]:
			var r := _numv(raw[0])
			var g := _numv(raw[1])
			var b := _numv(raw[2])
			var a := _numv(raw[3]) \
				if raw.size() == 4 else fallback.a
			return _colorv(Color(
				fallback.r if is_nan(r) else r,
				fallback.g if is_nan(g) else g,
				fallback.b if is_nan(b) else b,
				fallback.a if is_nan(a) else a),
				fallback)
		return fallback
	if raw is Dictionary:
		if _has_key(raw, "r") or _has_key(raw, "g") \
				or _has_key(raw, "b"):
			return _colorv([
				_fetch(raw, "r", fallback.r),
				_fetch(raw, "g", fallback.g),
				_fetch(raw, "b", fallback.b),
				_fetch(raw, "a", fallback.a)], fallback)
		for key in ["color", "value", "fill",
				"track", "grabber"]:
			if _has_key(raw, key):
				return _colorv(_fetch(raw, key),
					fallback)
		if raw.size() == 1:
			return _colorv(raw.values()[0], fallback)
	return fallback
static func _clean_color(raw: Variant,
		fallback: Color) -> Color:
	return _colorv(raw, fallback)
func _sanitize() -> void:
	var fit := maxf(0.0,
		(minf(size.x, size.y) - 121.0) * 0.5)
	var inset_raw := _numv(inset)
	inset = clampf(inset_raw, 0.0, fit) \
		if is_finite(inset_raw) else minf(28.0, fit)
	gold = _clean_color(gold, Color(0.92, 0.72, 0.28))
	gold_dark = _clean_color(gold_dark,
		Color(0.55, 0.38, 0.12))
	gold_light = _clean_color(gold_light,
		Color(1.0, 0.88, 0.5))
	leaf = _clean_color(leaf, Color(0.3, 0.62, 0.28))
	leaf_dark = _clean_color(leaf_dark,
		Color(0.16, 0.4, 0.18))
	leaf_light = _clean_color(leaf_light,
		Color(0.55, 0.82, 0.4))
	gem = _clean_color(gem, Color(0.62, 0.3, 0.95))
	gem_dark = _clean_color(gem_dark,
		Color(0.36, 0.14, 0.66))
	gem_light = _clean_color(gem_light,
		Color(0.85, 0.62, 1.0))


func _draw() -> void:
	_sanitize()
	var r := Rect2(Vector2(inset, inset),
		size - Vector2(inset, inset) * 2.0)
	if r.size.x < 120.0 or r.size.y < 120.0:
		return
	# Soft shadow just outside the gold, so the frame
	# lifts off the painting instead of printing on it.
	draw_rect(r.grow(5.0), Color(0, 0, 0, 0.35), false, 7.0)
	draw_rect(r.grow(1.5), gold_dark, false, 5.0)
	draw_rect(r, gold, false, 2.5)
	draw_rect(r.grow(-9.0),
		Color(gold.r, gold.g, gold.b, 0.55), false, 1.2)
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
	if not is_finite(length) or length < 1.0:
		return
	var dir := (b - a) / length
	var normal := Vector2(-dir.y, dir.x) * side
	var points := PackedVector2Array()
	var steps := maxi(24, int(length / 14.0))
	for i in steps + 1:
		var t := float(i) / float(steps)
		var wave := sin(t * length * 0.045) * 5.0
		points.append(a + dir * length * t + normal * wave)
	draw_polyline(points, leaf_dark, 4.5, true)
	draw_polyline(points, leaf, 2.2, true)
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
	if not base.is_finite() or not dir.is_finite() \
			or dir.length() < 0.001 \
			or not is_finite(length) or length <= 0.0:
		return
	dir = dir.normalized()
	length = clampf(length, 0.0, 1000.0)
	var side := Vector2(-dir.y, dir.x)
	var tip := base + dir * length
	var mid := base + dir * length * 0.5
	var shape := PackedVector2Array([
		base, mid + side * length * 0.3, tip,
		mid - side * length * 0.3])
	draw_colored_polygon(shape, leaf_dark)
	var inner := PackedVector2Array([
		base + dir * 2.0,
		mid + side * length * 0.18,
		tip - dir * 2.0,
		mid - side * length * 0.18])
	draw_colored_polygon(inner, leaf)
	draw_line(base, tip, leaf_light, 1.2, true)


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
	draw_polyline(points, gold, 1.6, true)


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
		draw_polyline(points, gold_light, 2.0, true)
	_leaf(corner + inward * Vector2(16, 6),
		Vector2(inward.x, inward.y * 0.4).normalized(), 24.0)
	_leaf(corner + inward * Vector2(6, 16),
		Vector2(inward.x * 0.4, inward.y).normalized(), 24.0)
	_gem(corner, 13.0)


## Faceted gem in the palette colors: dark body, lit
## upper facet, white sparkle.
func _gem(center: Vector2, radius: float) -> void:
	if not center.is_finite() or not is_finite(radius) \
			or radius <= 0.0:
		return
	radius = clampf(radius, 0.0, 1000.0)
	draw_circle(center, radius * 1.45,
		Color(gem.r, gem.g, gem.b, 0.22))
	var top := center + Vector2(0, -radius)
	var right := center + Vector2(radius * 0.72, 0)
	var bottom := center + Vector2(0, radius)
	var left := center + Vector2(-radius * 0.72, 0)
	draw_colored_polygon(
		PackedVector2Array([top, right, bottom, left]), gem_dark)
	draw_colored_polygon(
		PackedVector2Array([top, right, center, left]), gem)
	draw_colored_polygon(PackedVector2Array([
		top, center + Vector2(radius * 0.3, -radius * 0.2),
		center, left + Vector2(radius * 0.2, -radius * 0.15)]),
		gem_light)
	draw_polyline(PackedVector2Array(
		[top, right, bottom, left, top]), gold_light, 1.4, true)
	draw_circle(center + Vector2(-radius * 0.22,
		-radius * 0.38), radius * 0.16, Color.WHITE)

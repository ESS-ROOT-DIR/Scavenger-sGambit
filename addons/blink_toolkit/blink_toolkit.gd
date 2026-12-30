class_name BlinkToolkit
extends RefCounted
## Blink toolkit: destination truth for a short
## teleport. A phasing blinker passes through
## structures; a solid blinker cannot cross them.
## Structures are footprint circles (anchor + radius)
## on the ground plane. Blocked only when the
## destination lands inside a footprint or the
## segment crosses one with both ends outside.
## Starting inside and blinking out is an escape,
## never a trap; landing beside a structure, not in
## it, never cancels.
## Pure geometry, no scene tree, no singleton: the
## caller owns distance, map clamp, terrain height,
## and which blinkers phase. Anchors are Vector2
## ground positions (x, z). Radius is caller config.
## Install: one preload line per caller.
##
## Junk is inert, never NAN: junk distance/dir/
## from/target clean or stay, distance and radius
## clamp finite, NAN/negative radius reads shipped
## (zero still disables), NAN/INF anchors skipped.
## Round 138: entry points take Variant (typed args
## script-errored on junk), phase counts only as
## explicit bool, bool is not a distance or radius,
## Vector3/int-twin anchors block like Vector2,
## packed anchors keep blocking, junk containers
## are inert.
## Round 177: string/container distance and radius
## land (bool is not a number), array/dict/wrapped/
## string vector shapes land for from/dir/target,
## single, keyed, wrapped, array-entry, and packed
## Vector3 anchors block; phase stays explicit bool
## only and junk containers stay inert.

## Default structure footprint radius, meters.
const FOOTPRINT_RADIUS := 4.0


static func _clean_vec(v: Vector3) -> Vector3:
	return Vector3(
		0.0 if is_nan(v.x) else clampf(v.x, -1000000.0, 1000000.0),
		0.0 if is_nan(v.y) else clampf(v.y, -1000000.0, 1000000.0),
		0.0 if is_nan(v.z) else clampf(v.z, -1000000.0, 1000000.0))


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
	if v is Array and v.size() == 1:
		return _numv(v[0])
	if v is PackedFloat64Array and v.size() == 1:
		return _numv(v[0])
	if v is PackedFloat32Array and v.size() == 1:
		return _numv(v[0])
	if v is PackedInt64Array and v.size() == 1:
		return _numv(v[0])
	if v is PackedInt32Array and v.size() == 1:
		return _numv(v[0])
	if v is Dictionary:
		for key in ["value", "count", "n", "amount", "distance", "radius", "dist"]:
			if _has_key(v, key):
				return _numv(_fetch(v, key))
	return NAN
## Raw vector shape, components may be NAN; null
## when the shape itself is junk. Vector2 ground
## reads (x, z); array/dict/string shapes too.
static func _vec3_raw(v: Variant) -> Variant:
	if v is Vector3:
		return v
	if v is Vector3i:
		return Vector3(v)
	if v is Vector2:
		return Vector3(v.x, 0.0, v.y)
	if v is Vector2i:
		return Vector3(v.x, 0.0, v.y)
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var s := String(v).strip_edges() \
			.trim_prefix("(").trim_suffix(")")
		var parts := s.split(",")
		if parts.size() in [2, 3]:
			var nums := []
			for part in parts:
				nums.append(_numv(part))
			if nums.all(func(n): return is_finite(n)):
				if nums.size() == 2:
					return Vector3(nums[0], 0.0, nums[1])
				return Vector3(nums[0], nums[1], nums[2])
		return null
	var rows: Array = []
	if v is Array:
		rows = v
	elif v is PackedFloat64Array \
			or v is PackedFloat32Array \
			or v is PackedInt64Array \
			or v is PackedInt32Array:
		rows = Array(v)
	elif v is PackedVector3Array and v.size() == 1:
		return v[0]
	elif v is PackedVector2Array and v.size() == 1:
		return Vector3(v[0].x, 0.0, v[0].y)
	if rows.size() == 1:
		return _vec3_raw(rows[0])
	if rows.size() in [2, 3]:
		var nums := []
		for entry in rows:
			nums.append(_numv(entry))
		if nums.any(func(n): return is_nan(n)):
			return null
		if nums.size() == 2:
			return Vector3(nums[0], 0.0, nums[1])
		return Vector3(nums[0], nums[1], nums[2])
	if v is Dictionary:
		if _has_key(v, "x") and _has_key(v, "z"):
			var y := _numv(_fetch(v, "y", 0.0))
			var x := _numv(_fetch(v, "x"))
			var z := _numv(_fetch(v, "z"))
			if is_nan(x) or is_nan(y) or is_nan(z):
				return null
			return Vector3(x, y, z)
		for key in ["position", "from", "target",
				"dir", "direction", "anchor",
				"point", "value"]:
			if _has_key(v, key):
				return _vec3_raw(_fetch(v, key))
		if v.size() == 1:
			return _vec3_raw(v.values()[0])
	return null


static func _vec3(v: Variant) -> Variant:
	var raw: Variant = _vec3_raw(v)
	if raw == null:
		return null
	return _clean_vec(raw)


static func _num(v: Variant, fallback: float) -> float:
	var n := _numv(v)
	return fallback if is_nan(n) else n


static func _clean_radius(radius: Variant) -> float:
	var r := _num(radius, NAN)
	if r == 0.0:
		return 0.0
	if not is_finite(r) or r < 0.0:
		return FOOTPRINT_RADIUS
	return minf(r, 1000.0)


## Cleaned ground points from an anchor container.
## Single, keyed, wrapped, and array-entry shapes
## land; junk and non-finite anchors drop.
static func _anchors_into(v: Variant, out: Array) -> void:
	var raw: Variant = _vec3_raw(v)
	if raw != null and raw.is_finite():
		var point := Vector2(raw.x, raw.z)
		if point not in out:
			out.append(point)
		return
	if v is PackedVector2Array \
			or v is PackedVector3Array:
		for entry in v:
			_anchors_into(entry, out)
		return
	if v is Array:
		for entry in v:
			if entry is Array and entry.size() == 2 \
					and typeof(entry[0]) in [TYPE_STRING,
						TYPE_STRING_NAME] \
					and _vec3_raw(entry[1]) != null:
				_anchors_into(entry[1], out)
			else:
				_anchors_into(entry, out)
		return
	if v is Dictionary:
		for key in ["anchors", "items", "points",
				"list", "value"]:
			if _has_key(v, key):
				_anchors_into(_fetch(v, key), out)
				return
		for entry in v.values():
			_anchors_into(entry, out)


static func _anchors(v: Variant) -> Array:
	var out := []
	_anchors_into(v, out)
	return out
static func _phases(v: Variant) -> bool:
	return typeof(v) == TYPE_BOOL and v


## Blink destination, or `from` unchanged when a
## solid blink is blocked. dir is caller-normalized.
static func dest(can_phase: Variant, from: Variant,
		dir: Variant, distance: Variant,
		anchors: Variant,
		footprint_radius: Variant = FOOTPRINT_RADIUS) -> Vector3:
	var origin: Variant = _vec3(from)
	if origin == null:
		return Vector3.ZERO
	var start: Vector3 = origin
	var heading: Variant = _vec3(dir)
	var step_dir: Vector3 = heading if heading != null \
		else Vector3.ZERO
	if step_dir.length_squared() > 0.000001:
		step_dir = step_dir.normalized()
	else:
		step_dir = Vector3.ZERO
	var dist := _num(distance, 0.0)
	dist = 0.0 if is_nan(dist) else clampf(dist, 0.0, 1000.0)
	var radius := _clean_radius(footprint_radius)
	var to: Vector3 = start + step_dir * dist
	if _phases(can_phase) or radius <= 0.0:
		return to
	var a := Vector2(start.x, start.z)
	var b := Vector2(to.x, to.z)
	for c_v in _anchors(anchors):
		var c: Vector2 = c_v
		if b.distance_to(c) < radius:
			return start
		if a.distance_to(c) < radius:
			continue
		var ab := b - a
		var len2 := ab.length_squared()
		var t := 0.0 if len2 <= 0.0001 else clampf(
			(c - a).dot(ab) / len2, 0.0, 1.0)
		if (a + ab * t).distance_to(c) < radius:
			return start
	return to


## Displacement landing truth: every teleport or
## knockback displacement resolves its landing
## against structure footprints. A phasing body
## passes through but never lands inside a solid:
## a target inside a footprint extends along travel
## to clear ground beyond it, falling back to the
## entry face when no clear ground exists. A solid
## body stops at the wall face and never tunnels
## through. Starting inside is an escape, never a
## trap. Y is the caller's terrain read; this owns
## XZ. Anchors are Vector2 ground positions; junk
## anchors are skipped; radius is caller config.
static func _inside(p: Vector2, anchors: Array,
		footprint_radius: float) -> bool:
	for c in anchors:
		if p.distance_to(c) < footprint_radius:
			return true
	return false


static func resolve(from: Variant, target: Variant,
		anchors: Variant, phase_through: Variant,
		footprint_radius: Variant = FOOTPRINT_RADIUS) -> Vector3:
	var origin: Variant = _vec3(from)
	if origin == null:
		return Vector3.ZERO
	var start: Vector3 = origin
	var goal: Variant = _vec3(target)
	if goal == null:
		return start
	var dest_pos: Vector3 = goal
	if not dest_pos.is_finite():
		return start
	var radius := _clean_radius(footprint_radius)
	if radius <= 0.0:
		return dest_pos
	var points := _anchors(anchors)
	var a := Vector2(start.x, start.z)
	var b := Vector2(dest_pos.x, dest_pos.z)
	if points.is_empty() or _inside(a, points, radius):
		return dest_pos
	if _phases(phase_through):
		if not _inside(b, points, radius):
			return dest_pos
		var dir := b - a
		if dir.length() < 0.01:
			return dest_pos
		dir = dir.normalized()
		# Extend through the solid to clear ground.
		var probe := b
		for i in 24:
			probe += dir * 0.5
			if not _inside(probe, points, radius):
				return Vector3(probe.x, dest_pos.y, probe.y)
		# No clear ground beyond: fall back to the
		# entry face instead of landing inside.
		probe = b
		for i in 24:
			probe -= dir * 0.5
			if not _inside(probe, points, radius):
				return Vector3(probe.x, dest_pos.y, probe.y)
		return start
	# Solid: earliest footprint entry along the
	# segment stops the displacement at the face.
	var ab := b - a
	var len2 := ab.length_squared()
	if len2 <= 0.0001:
		return dest_pos
	var stop_t := 1.0
	for c_v in points:
		var c: Vector2 = c_v
		var rel := a - c
		var qa := len2
		var qb := 2.0 * rel.dot(ab)
		var qc := rel.length_squared() - radius * radius
		var disc := qb * qb - 4.0 * qa * qc
		if disc < 0.0:
			continue
		var t := (-qb - sqrt(disc)) / (2.0 * qa)
		if t >= 0.0 and t < stop_t:
			stop_t = t
	if stop_t >= 1.0:
		return dest_pos
	var hit := a + ab * maxf(stop_t - 0.01, 0.0)
	return Vector3(hit.x, dest_pos.y, hit.y)

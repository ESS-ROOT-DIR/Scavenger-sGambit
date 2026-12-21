extends RefCounted
## Blink destination truth (SG1-145 residual).
## Merlin blinks through structures (phase); Hyperion
## cannot cross them. Old check cancelled any sample
## within 8m of a structure anchor, so landing beside
## a hut, not in it, still cancelled. Footprint is
## the same 4m anchor obstacle circle the monk kick
## sweep uses. Blocked only when the destination is
## inside a footprint or the segment crosses one with
## both ends outside. Starting inside and blinking
## out is an escape, never a trap.
const FOOTPRINT_RADIUS := 4.0

static func dest(class_id: String, from: Vector3,
		dir: Vector3, distance: float,
		anchors: Array) -> Vector3:
	var to: Vector3 = from + dir * distance
	if class_id != "starfall":
		return to
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	for anchor in anchors:
		var c: Vector2 = anchor
		if b.distance_to(c) < FOOTPRINT_RADIUS:
			return from
		if a.distance_to(c) < FOOTPRINT_RADIUS:
			continue
		var ab := b - a
		var len2 := ab.length_squared()
		var t := 0.0 if len2 <= 0.0001 else clampf(
			(c - a).dot(ab) / len2, 0.0, 1.0)
		if (a + ab * t).distance_to(c) \
				< FOOTPRINT_RADIUS:
			return from
	return to

## Displacement landing truth (round eighty, all
## characters hopping/stuck matrix): every teleport
## or knockback displacement resolves its landing
## against structure footprints. Phase (Merlin)
## passes through but never lands inside a solid:
## a dest inside a footprint extends along travel
## to clear ground beyond it. Non-phase stops at
## the wall face and never tunnels through.
## Starting inside is an escape, never a trap.
## Y is the caller's terrain read; this owns XZ.
static func _inside(p: Vector2, anchors: Array) -> bool:
	for anchor in anchors:
		if p.distance_to(anchor) < FOOTPRINT_RADIUS:
			return true
	return false

static func resolve(from: Vector3, dest: Vector3,
		anchors: Array, phase_through: bool) -> Vector3:
	var a := Vector2(from.x, from.z)
	var b := Vector2(dest.x, dest.z)
	if anchors.is_empty() or _inside(a, anchors):
		return dest
	if phase_through:
		if not _inside(b, anchors):
			return dest
		var dir := b - a
		if dir.length() < 0.01:
			return dest
		dir = dir.normalized()
		# Extend through the solid to clear ground.
		var probe := b
		for i in 24:
			probe += dir * 0.5
			if not _inside(probe, anchors):
				return Vector3(probe.x, dest.y, probe.y)
		# No clear ground beyond: fall back to the
		# entry face instead of landing inside.
		probe = b
		for i in 24:
			probe -= dir * 0.5
			if not _inside(probe, anchors):
				return Vector3(probe.x, dest.y, probe.y)
		return from
	# Non-phase: earliest footprint entry along the
	# segment stops the displacement at the face.
	var ab := b - a
	var len2 := ab.length_squared()
	if len2 <= 0.0001:
		return dest
	var stop_t := 1.0
	for anchor in anchors:
		var c: Vector2 = anchor
		var rel := a - c
		var qa := len2
		var qb := 2.0 * rel.dot(ab)
		var qc := rel.length_squared() \
			- FOOTPRINT_RADIUS * FOOTPRINT_RADIUS
		var disc := qb * qb - 4.0 * qa * qc
		if disc < 0.0:
			continue
		var t := (-qb - sqrt(disc)) / (2.0 * qa)
		if t >= 0.0 and t < stop_t:
			stop_t = t
	if stop_t >= 1.0:
		return dest
	var hit := a + ab * maxf(stop_t - 0.01, 0.0)
	return Vector3(hit.x, dest.y, hit.y)

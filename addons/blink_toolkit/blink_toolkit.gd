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

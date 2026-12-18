extends RefCounted
## Graceful heightmap traversal (Micheal): no hopping hills
## unless jump. Most terrain is traversable by every character;
## extreme slopes climb at extreme reduced speed instead of
## blocking or launching. Walls stay walls (climb classes).

## Speed multiplier for an uphill grade (rise over run).
## Flat/gentle full speed, walkable 0.45 about 65%, climbable
## 0.90 about 32%, extreme 1.4 about 16%, floor 12%.
static func slope_speed_mult(grade: float) -> float:
	if grade <= 0.10:
		return 1.0
	if grade <= 0.45:
		return lerpf(1.0, 0.65, (grade - 0.10) / 0.35)
	if grade <= 0.90:
		return lerpf(0.65, 0.32, (grade - 0.45) / 0.45)
	return clampf(lerpf(0.32, 0.14, (grade - 0.90) / 0.60), 0.12, 0.32)

## Uphill grade along wish from a floor normal. Downhill and
## cross-slope read zero: only climbing slows.
static func uphill_grade(floor_normal: Vector3, wish: Vector3) -> float:
	if floor_normal.y <= 0.05:
		return 0.0
	var flat := Vector3(wish.x, 0, wish.z)
	if flat.length() < 0.01:
		return 0.0
	flat = flat.normalized()
	var downhill := Vector3(floor_normal.x, 0, floor_normal.z)
	if downhill.length() < 0.01:
		return 0.0
	var rise_over_run := downhill.length() / floor_normal.y
	return maxf(0.0, rise_over_run * flat.dot(-downhill.normalized()))

extends RefCounted
## Slope plant (Micheal 2026-12-20 11:15): characters
## still bouncing, half floating through the ground on
## Act 3/4 slopes. Two mechanisms, terrain untouched:
##
## 1. Grounded stick: rival/creature motors held vy=0
## grounded and the player a flat -0.5, so running
## downhill on a steep face the surface fell away
## faster than the body, floor snap never engaged
## (vy must be downward), gravity built, slam,
## repeat porpoise bounce. stick_vy() returns the
## downward velocity that tracks the surface drop
## rate along the actual flat velocity.
##
## 2. Visual plant: a vertical capsule on a steep face
## rests on its uphill side; the uphill terrain cuts
## through the shins while the downhill foot floats
## (measured up to ~1m penetration cross-slope).
## plant() tilts the visual partway toward the floor
## normal about the feet and lifts it by half the
## geometric penetration, so feet read planted.
##
## Pure math; caller owns bodies and smoothing.
## Remove the preloads and calls to uninstall.

# Tilt cap lowered round sixty-one (Micheal 05:07): farm
# player tilted ~45 degrees walking a plot bed's vertical
# side. Feet plant, body stays near upright: cap ~24.
# Deadband round sixty-two (Micheal 2026-12-21 05:33):
# "now my guy is walking around all funky" on the farm.
# Plant fired on any slope over ~2.5 degrees, so gentle
# farm ground leaned him constantly as the normal
# wandered. Under 20 degrees is walking, not planting:
# plain upright. Steep Act faces plant as before, tilt
# ramping in past the deadband so onset never pops.
const TILT_FRACTION := 0.75
const TILT_CAP_RAD := 0.42 # about 24 degrees
const PLANT_DEADBAND_RAD := 0.35 # about 20 degrees
const PLANT_MIN_NORMAL_Y := 0.9397 # cos(20 degrees)
const LIFT_FRACTION := 0.5
const CAPSULE_RADIUS := 0.35
const MIN_STICK := -0.5
const MAX_STICK := -14.0

## Downward velocity that keeps a grounded body glued
## while the surface drops under it. flat_velocity is
## the body's horizontal velocity this frame; the
## surface height change rate along it is v . grad,
## grad = -normal.xz / normal.y. Uphill and flat keep
## the gentle -0.5 snap press.
static func stick_vy(flat_velocity: Vector3,
		floor_normal: Vector3) -> float:
	if floor_normal.y <= 0.05:
		return MIN_STICK
	var grad := Vector2(-floor_normal.x,
		-floor_normal.z) / floor_normal.y
	var drop_rate := Vector2(flat_velocity.x,
		flat_velocity.z).dot(grad)
	return clampf(minf(MIN_STICK, drop_rate - 0.5),
		MAX_STICK, MIN_STICK)

## Geometric shin penetration of a vertical capsule
## resting on a plane with this normal: uphill terrain
## rise across the radius minus the origin float.
static func penetration(floor_normal: Vector3,
		radius: float = CAPSULE_RADIUS) -> float:
	var ny := clampf(floor_normal.y, 0.05, 1.0)
	var theta := acos(ny)
	return clampf(radius * tan(theta)
		- radius * (1.0 / ny - 1.0), 0.0, 0.35)

## Visual plant for one body: {basis, offset} where
## basis = tilt * yaw and offset places the visual
## origin (authored at +0.85 over the feet) so the
## feet stay over the body origin, lifted by half the
## penetration. Airborne or flat: plain yaw at +0.85.
static func plant(floor_normal: Vector3, yaw: float,
		grounded: bool,
		visual_lift: float = 0.85) -> Dictionary:
	var yaw_basis := Basis(Vector3.UP, yaw)
	if not grounded \
			or floor_normal.y >= PLANT_MIN_NORMAL_Y:
		return {"basis": yaw_basis,
			"offset": Vector3(0, visual_lift, 0)}
	var n := floor_normal.normalized()
	var axis := Vector3.UP.cross(n)
	if axis.length() < 0.001:
		return {"basis": yaw_basis,
			"offset": Vector3(0, visual_lift, 0)}
	axis = axis.normalized()
	var slope := acos(clampf(n.y, -1.0, 1.0))
	var angle := minf(maxf(slope - PLANT_DEADBAND_RAD,
		0.0) * TILT_FRACTION, TILT_CAP_RAD)
	var tilt := Basis(axis, angle)
	var lift := penetration(n) * LIFT_FRACTION \
		* clampf(angle / TILT_CAP_RAD, 0.0, 1.0)
	return {"basis": tilt * yaw_basis,
		"offset": Vector3(0, lift, 0)
			+ visual_lift * (tilt * Vector3.UP)}

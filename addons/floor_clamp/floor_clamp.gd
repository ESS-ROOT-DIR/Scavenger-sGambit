extends RefCounted
## Floor clamp (Micheal 2026-12-20 07:47): Act 3
## heightmap made rivals bounce and unable to act,
## player too. Terrain untouched. The old failsafe
## teleported a sunk body 3m above the floor, gravity
## dropped it back into the slope, repeat bounce.
## Now: lift only when below threshold, settle at
## floor + 0.05 with vertical velocity damped to a
## grounded -0.5, and a per-body cooldown stops repeat
## lifts. Deep under-map bodies rescue immediately.
## Pure decision; caller owns bodies and terrain.

const SINK_THRESHOLD := 0.5
const SETTLE_OFFSET := 0.05
const SETTLE_VY := -0.5
const COOLDOWN_SECONDS := 1.0
const DEEP_SINK := 3.0

## y/floor_y world heights, now/last_lift seconds.
## Returns {lift, y, vy}: lift true settles the body.
static func decide(y: float, floor_y: float,
		now: float, last_lift: float) -> Dictionary:
	var sink := floor_y - y
	if sink <= SINK_THRESHOLD:
		return {"lift": false, "y": y, "vy": 0.0}
	if sink <= DEEP_SINK \
			and now - last_lift < COOLDOWN_SECONDS:
		return {"lift": false, "y": y, "vy": 0.0}
	return {"lift": true, "y": floor_y + SETTLE_OFFSET,
		"vy": SETTLE_VY}

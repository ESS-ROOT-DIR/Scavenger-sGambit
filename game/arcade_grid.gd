extends RefCounted
## Shared 2D primitives for classic cartridge games. Pure math,
## caller applies. Ready to lift into the assets repo
## (addons/arcade/). This is the "grid / bounce / wrap /
## formation" layer arcade_catalog.gd counts demand for: build
## it once, twenty games stand on it.

## --- grid ---------------------------------------------------

static func in_bounds(cell: Vector2i, board: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 \
		and cell.x < board.x and cell.y < board.y

## One grid step. walls is a Dictionary used as a set:
## {Vector2i: true}. Blocked steps return the original cell;
## the caller reads moved = (result != cell).
static func step_cell(cell: Vector2i, dir: Vector2i,
		board: Vector2i, walls: Dictionary) -> Vector2i:
	var next := cell + dir
	if not in_bounds(next, board) or walls.has(next):
		return cell
	return next

## Push rules (Crate Keeper): can the player at `cell` step
## into `dir`, pushing a crate if one is there? crates is a
## set Dictionary. Returns {"player": cell, "crate_from": cell
## or null, "crate_to": cell or null, "moved": bool}.
static func push_step(cell: Vector2i, dir: Vector2i,
		board: Vector2i, walls: Dictionary,
		crates: Dictionary) -> Dictionary:
	var next := cell + dir
	if not in_bounds(next, board) or walls.has(next):
		return {"player": cell, "moved": false}
	if crates.has(next):
		var beyond := next + dir
		if not in_bounds(beyond, board) or walls.has(beyond) \
				or crates.has(beyond):
			return {"player": cell, "moved": false}
		return {"player": next, "moved": true,
			"crate_from": next, "crate_to": beyond}
	return {"player": next, "moved": true}

## Cells a blast reaches from origin, cross-shaped, stopped by
## walls (Blast Maze, Sky Shield ground bursts). Range counts
## cells out from the origin in each direction.
static func blast_cells(origin: Vector2i, range_cells: int,
		board: Vector2i, walls: Dictionary) -> Array:
	var cells: Array = [origin]
	for dir in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP,
			Vector2i.DOWN]:
		var cell := origin
		for i in range_cells:
			cell += dir
			if not in_bounds(cell, board) or walls.has(cell):
				break
			cells.append(cell)
	return cells

## --- free movement ------------------------------------------

## Wrap a position into a board rectangle (Drift Rocks,
## Lance Riders, maze tunnels). Exact edge wraps to far edge.
static func wrap_pos(pos: Vector2, size: Vector2) -> Vector2:
	return Vector2(fposmod(pos.x, size.x),
		fposmod(pos.y, size.y))

## One-dimensional bounce inside [lo, hi]. Returns
## [new_pos, new_vel, hit]. Overshoot reflects instead of
## clamping, so fast balls do not stick to walls.
static func bounce_1d(pos: float, vel: float, lo: float,
		hi: float) -> Array:
	var next := pos + vel
	var hit := false
	if next < lo:
		next = lo + (lo - next)
		vel = absf(vel)
		hit = true
	elif next > hi:
		next = hi - (next - hi)
		vel = -absf(vel)
		hit = true
	return [clampf(next, lo, hi), vel, hit]

## Paddle bounce direction: where the ball lands on the paddle
## (-1 left edge .. 1 right edge) sets the rebound angle, up
## to max_angle degrees from vertical. Returns a unit vector
## pointing up (negative y). Center hits go straight up; edge
## hits leave at the steepest angle, never horizontal.
static func paddle_bounce(offset: float,
		max_angle_deg := 65.0) -> Vector2:
	var clamped := clampf(offset, -1.0, 1.0)
	var angle := deg_to_rad(clamped * max_angle_deg)
	return Vector2(sin(angle), -cos(angle)).normalized()

static func aabb_overlap(a_pos: Vector2, a_size: Vector2,
		b_pos: Vector2, b_size: Vector2) -> bool:
	return a_pos.x < b_pos.x + b_size.x \
		and a_pos.x + a_size.x > b_pos.x \
		and a_pos.y < b_pos.y + b_size.y \
		and a_pos.y + a_size.y > b_pos.y

## --- formations and ramps -----------------------------------

## Formation sway (Invader Rows, Formation Strike): sideways
## step pattern plus a slow descent. Deterministic in tick, so
## replays and pins agree. Returns Vector2 offset in cells.
static func formation_offset(tick: int, sway_cells := 3,
		step_ticks := 30, drop_ticks := 600) -> Vector2:
	if step_ticks <= 0 or drop_ticks <= 0:
		return Vector2.ZERO
	var phase := (tick / step_ticks) % (sway_cells * 4)
	var x := 0
	if phase < sway_cells:
		x = phase
	elif phase < sway_cells * 3:
		x = sway_cells * 2 - phase
	else:
		x = phase - sway_cells * 4
	return Vector2(x, tick / drop_ticks)

## Difficulty ramp: interval shrinks by the catalog ramp each
## level, never below floor_value. Speed ramps use the inverse
## (multiply), interval ramps use this.
static func ramp_interval(base: float, ramp: float,
		level: int, floor_value: float) -> float:
	if level <= 1:
		return base
	return maxf(floor_value,
		base / pow(ramp, float(level - 1)))

static func ramp_speed(base: float, ramp: float,
		level: int, cap: float) -> float:
	if level <= 1:
		return base
	return minf(cap, base * pow(ramp, float(level - 1)))

## Lane speed/direction table (River Crossing): lane index
## alternates direction, speed grows with level.
static func lane_velocity(lane: int, level: int,
		base := 1.0) -> float:
	var dir := 1.0 if lane % 2 == 0 else -1.0
	return dir * base * (1.0 + 0.15 * float(maxi(0, level - 1))) \
		* (1.0 + 0.1 * float(lane % 3))

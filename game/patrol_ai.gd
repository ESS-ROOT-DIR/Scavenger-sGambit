extends RefCounted
## Patrol / chase / flee decisions for classic cartridge
## enemies. Pure caller-applies module, ready for the assets
## repo. Second most-demanded shared module in the catalog
## (5 games). Decisions only: the game owns bodies, physics,
## and animation; this owns which way and whether to hop.
##
## Enemy state the caller keeps:
##   {"pos": Vector2, "dir": -1|1, "mode": "patrol"|"chase"|
##    "flee"|"angry", "platform": Rect2, "speed": float}
## decide() returns {"dir": -1|0|1, "hop": bool,
## "mode": String} for this tick.

const EDGE_MARGIN := 6.0
const CHASE_RANGE := 260.0
const FLEE_RANGE := 120.0

static func decide(enemy: Dictionary, target_pos: Vector2,
		target_valid: bool, tick: int) -> Dictionary:
	var pos: Vector2 = enemy.get("pos", Vector2.ZERO)
	var platform: Rect2 = enemy.get("platform", Rect2())
	var dir := int(enemy.get("dir", 1))
	if dir == 0:
		dir = 1
	var mode := str(enemy.get("mode", "patrol"))
	# Platform edges always win: patrols turn, chasers do not
	# walk off into the pit unless the game allows drops.
	if platform.size.x > 0.0:
		if pos.x <= platform.position.x + EDGE_MARGIN:
			dir = 1
		elif pos.x >= platform.end.x - EDGE_MARGIN:
			dir = -1
	var hop := false
	if target_valid:
		var dx := target_pos.x - pos.x
		var dy := target_pos.y - pos.y
		var dist := Vector2(dx, dy).length()
		match mode:
			"chase", "angry":
				if dist <= CHASE_RANGE * (1.6
						if mode == "angry" else 1.0) \
						and absf(dx) > 8.0:
					var want := 1 if dx > 0.0 else -1
					# Edge rule still holds unless angry.
					if mode == "angry" \
							or platform.size.x <= 0.0 \
							or (want > 0 and pos.x
								< platform.end.x
								- EDGE_MARGIN) \
							or (want < 0 and pos.x
								> platform.position.x
								+ EDGE_MARGIN):
						dir = want
				# Hop up toward a target on a higher platform,
				# on a deterministic cadence per enemy.
				hop = dy < -40.0 and (tick
					+ int(pos.x)) % 90 == 0
			"flee":
				if dist <= FLEE_RANGE and absf(dx) > 4.0:
					dir = -1 if dx > 0.0 else 1
	return {"dir": dir, "hop": hop, "mode": mode}

## Speed by mode: angry is the escaped-from-bubble state,
## faster and wider-ranging, the classic punishment.
static func speed_for(enemy: Dictionary) -> float:
	var base := float(enemy.get("speed", 60.0))
	match str(enemy.get("mode", "patrol")):
		"chase":
			return base * 1.25
		"flee":
			return base * 1.4
		"angry":
			return base * 1.7
	return base

## Nearest valid target among player positions, or -1.
## Co-op enemies split on whoever is closest; ties keep the
## lower player index so both peers agree.
static func nearest_target(pos: Vector2,
		targets: Array) -> int:
	var best := -1
	var best_dist := INF
	for i in targets.size():
		var t: Variant = targets[i]
		if t == null:
			continue
		var d := pos.distance_squared_to(t)
		if d < best_dist:
			best_dist = d
			best = i
	return best

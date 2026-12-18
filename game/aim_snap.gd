extends RefCounted
## Aim snap by device (Micheal, 2026-12-16): controller and
## touch get target snapping so shots actually hit, with a tiny
## lead inside the cone; mouse on PC gets an extremely tight
## cone and aims exactly where the player points and clicks.
##
## Pure selection + lead math; main.gd owns device tracking,
## the camera ray, and facing. AimCone stays the melee
## selection helper it was; this layer decides per device how
## wide the cone is, how targets score, and how much lead a
## snapped shot carries.
##
## Profiles:
## - snap (touch / pad / keyboard): projectile cone 45 degree
##   half-angle, melee 50 (swing arc is wide, snap should not
##   fight it). Score blends distance and angle so the target
##   you are roughly facing beats a nearer one at the cone
##   edge. A snapped projectile target sticks while it stays
##   in reach, and a close threat outside the cone still snaps
##   when nothing in the cone does: Artemis kiting sideways or
##   backwards must not shoot past the rival chasing her.
##   Lead is a real intercept at actual projectile speed.
## - mouse: 4 degree half-angle around the cursor ray. Inside
##   it, snap to the target. Outside it, no snap at all: the
##   shot goes exactly at the clicked point.

const AimCone := preload("res://game/aim_cone.gd")

const SNAP_PROJECTILE_DOT := 0.7071  # cos 45 deg
const SNAP_MELEE_DOT := 0.643  # cos 50 deg
const MOUSE_DOT := 0.9976  # cos 4 deg
const LEAD_FACTOR := 0.75
## Intercept lead cap: enough for a strafing rival at bow
## range, bounded so a teleport-fast body cannot bend the
## shot sideways off the screen.
const LEAD_CAP := 2.2
## Close-threat fallback radius for projectile snap when the
## cone is empty (kiting Artemis, chaser at her shoulder).
const CLOSE_THREAT_RADIUS := 10.0
## Sticky lock score bonus, metres: the current snapped
## target wins ties and near-ties instead of flickering.
const STICKY_BONUS := 3.0
## Angle-weighted score shrinks distances (dead ahead 0.35x),
## so melee rival bonus is 0.2 here to match AimCone's effective
## 0.5 unweighted: bat in face still beats far rival.
const RIVAL_BONUS := 0.2
## Ranged rival priority is a preference, not absolute: a
## rival roughly faced beats a creature at the cone edge,
## but a creature dead ahead in your face beats a far rival
## at the edge. The old 100.0 made any rival in cone steal
## every shot.
const RANGED_RIVAL_BONUS := 4.0

static func profile_for(device: String) -> String:
	return "mouse" if device == "mouse" else "snap"

static func cone_dot(device: String, melee: bool) -> float:
	if profile_for(device) == "mouse":
		return MOUSE_DOT
	return SNAP_MELEE_DOT if melee else SNAP_PROJECTILE_DOT

## Angle from aim direction, horizontal plane (vertical never
## drops a bat, same rule as AimCone).
static func angle_dot(origin: Vector3, aim_dir: Vector3,
		target_pos: Vector3) -> float:
	var to := target_pos - origin
	to.y = 0.0
	var flat := Vector3(aim_dir.x, 0, aim_dir.z)
	if to.length() < 0.1 or flat.length() < 0.001:
		return -1.0
	return to.normalized().dot(flat.normalized())

static func in_cone(device: String, origin: Vector3,
		aim_dir: Vector3, target_pos: Vector3, reach: float,
		melee: bool) -> bool:
	var to := target_pos - origin
	to.y = 0.0
	var limit := reach + (AimCone.MELEE_REACH_BONUS if melee else 0.0)
	if to.length() > limit or to.length() < 0.1:
		return false
	return angle_dot(origin, aim_dir, target_pos) >= cone_dot(device, melee)

## Snap score: distance bent by angle. Dead ahead counts at
## 0.35x distance, cone edge at ~1x, so facing wins ties.
static func score(origin: Vector3, aim_dir: Vector3,
		target_pos: Vector3, is_rival: bool, melee: bool = true) -> float:
	var to := target_pos - origin
	to.y = 0.0
	var dot := clampf(angle_dot(origin, aim_dir, target_pos), -1.0, 1.0)
	var angle_frac := acos(dot) / deg_to_rad(60.0)
	var bonus := RIVAL_BONUS if melee else RANGED_RIVAL_BONUS
	return to.length() * (0.35 + 0.65 * clampf(angle_frac, 0.0, 1.0)) \
		- (bonus if is_rival else 0.0)

static func select(device: String, origin: Vector3,
		aim_dir: Vector3, reach: float, candidates: Array,
		rivals: Array, melee: bool,
		preferred: Node3D = null) -> Node3D:
	# Sticky projectile lock: a target already snapped stays
	# snapped while in reach, even strafing out of the cone.
	# Mouse stays exact and never sticks.
	if not melee and profile_for(device) == "snap" \
			and preferred != null and is_instance_valid(preferred) \
			and preferred in candidates:
		var to_pref := preferred.global_position - origin
		to_pref.y = 0.0
		if to_pref.length() <= reach and to_pref.length() >= 0.1:
			return preferred
	var best: Node3D = null
	var best_score := 1e9
	for foe in candidates:
		if not in_cone(device, origin, aim_dir, foe.global_position,
				reach, melee):
			continue
		var s := score(origin, aim_dir, foe.global_position, foe in rivals, melee)
		if foe == preferred:
			s -= STICKY_BONUS
		if s < best_score:
			best_score = s
			best = foe
	if best != null or melee or profile_for(device) == "mouse":
		return best
	# Cone empty: nearest close threat any direction. This is
	# the kiting case, chaser beside/behind the camera cone.
	var close_radius := minf(reach, CLOSE_THREAT_RADIUS)
	for foe in candidates:
		var to: Vector3 = foe.global_position - origin
		to.y = 0.0
		if to.length() > close_radius or to.length() < 0.1:
			continue
		var s: float = to.length() - (RANGED_RIVAL_BONUS if foe in rivals else 0.0)
		if s < best_score:
			best_score = s
			best = foe
	return best

## Lead for a snapped shot. Projectile: solved intercept at
## actual projectile speed (weapon speed x shooter scale),
## capped at LEAD_CAP metres. Melee: AimCone's contact-delay
## lead, unchanged. Mouse gets no lead: exact click means exact.
static func lead_offset(device: String, origin: Vector3,
		target: Node3D, weapon: Resource,
		speed_scale: float = 1.0) -> Vector3:
	if target == null or weapon == null:
		return Vector3.ZERO
	if profile_for(device) == "mouse":
		return Vector3.ZERO
	if str(weapon.get("mode")) == "melee":
		return AimCone.lead_offset(target, weapon)
	var vel: Vector3 = target.velocity if "velocity" in target else Vector3.ZERO
	vel.y = 0.0
	var speed := maxf(float(weapon.get("speed")) * maxf(speed_scale, 0.01), 1.0)
	var rel := target.global_position - origin
	rel.y = 0.0
	# Solve |rel + vel*t| = speed*t for the smallest t >= 0.
	var a := vel.length_squared() - speed * speed
	var b := 2.0 * rel.dot(vel)
	var c := rel.length_squared()
	var t := rel.length() / speed
	if absf(a) > 0.001:
		var disc := b * b - 4.0 * a * c
		if disc >= 0.0:
			var root := sqrt(disc)
			var t1 := (-b - root) / (2.0 * a)
			var t2 := (-b + root) / (2.0 * a)
			if t1 >= 0.0 and t2 >= 0.0:
				t = minf(t1, t2)
			elif t1 >= 0.0:
				t = t1
			elif t2 >= 0.0:
				t = t2
	elif absf(b) > 0.001 and -c / b >= 0.0:
		t = -c / b
	var lead := vel * t * LEAD_FACTOR
	if lead.length() > LEAD_CAP:
		lead = lead.normalized() * LEAD_CAP
	return lead

## Exact click point: where the cursor ray crosses the aim
## plane at target height. Falls back to a point far along the
## ray when the ray runs parallel or away.
static func click_point(ray_origin: Vector3, ray_dir: Vector3,
		plane_y: float) -> Vector3:
	if absf(ray_dir.y) < 0.001:
		return ray_origin + ray_dir * 40.0
	var t := (plane_y - ray_origin.y) / ray_dir.y
	if t <= 0.0:
		return ray_origin + ray_dir * 40.0
	return ray_origin + ray_dir * t

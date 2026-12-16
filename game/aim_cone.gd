extends RefCounted
## Player aim-cone selection, extracted from main _player_aim with
## two corrections found by sim:
## 1. Selection reach was weapon.reach while melee hit tolerance is
##    reach + 0.6: a bat at 1.6m with fists (reach 1.5) was dropped
##    by selection, swing went flat forward, whiff.
## 2. Rival priority was -100 score: any rival in cone stole aim
##    from a bat in the player's face. Capped at 0.5m now.
## Cone itself is clean: dot >= 0.5 is a 60 degree half-angle and
## vertical is excluded, so hunt height never drops a bat.
## Call site in main.gd, replacing _player_aim body:
##   var pick := AimCone.select(_player.global_position, forward,
##       float(weapon.reach), candidates, _rivals)
##   if pick == null: return (forward + Vector3.UP * 0.06).normalized()
##   return _player_attacker.lead(pick.global_position
##       + Vector3(0, 0.8, 0) + AimCone.lead_offset(pick, weapon), weapon)

const CONE_DOT := 0.5
const MELEE_REACH_BONUS := 0.6
const RIVAL_BONUS := 0.5
## Ranged keeps the old rival priority: bow aim at a rival 10m out
## must not be stolen by a creature near the player (scaffold pin
## "bow aims forward at rival"). Melee keeps nearest-wins so a bat
## in the face beats a far rival.
const RANGED_RIVAL_BONUS := 100.0

static func in_cone(origin: Vector3, forward: Vector3,
		target_pos: Vector3, reach: float, melee: bool = true) -> bool:
	var to := target_pos - origin
	to.y = 0.0
	var dist := to.length()
	var limit := reach + (MELEE_REACH_BONUS if melee else 0.0)
	if dist > limit or dist < 0.1:
		return false
	return to.normalized().dot(forward) >= CONE_DOT

static func score(origin: Vector3, target_pos: Vector3,
		is_rival: bool, melee: bool = true) -> float:
	var to := target_pos - origin
	to.y = 0.0
	var bonus := RIVAL_BONUS if melee else RANGED_RIVAL_BONUS
	return to.length() - (bonus if is_rival else 0.0)

## Nearest wins, rival bonus capped. Candidates are Node3D with
## global_position; rivals is the rival array for priority.
static func select(origin: Vector3, forward: Vector3, reach: float,
		candidates: Array, rivals: Array, melee: bool = true) -> Node3D:
	var best: Node3D = null
	var best_score := 1e9
	for foe in candidates:
		if not in_cone(origin, forward, foe.global_position, reach, melee):
			continue
		var s := score(origin, foe.global_position, foe in rivals, melee)
		if s < best_score:
			best_score = s
			best = foe
	return best

## Crossing-target lead for melee contact delay: aim where the bat
## will be when the swing lands, not where it was at button press.
## At 4.5 m/s and sword contact 0.126s that is 0.57m of travel.
static func lead_offset(target: Node3D, weapon: Resource) -> Vector3:
	if target == null or weapon == null:
		return Vector3.ZERO
	if str(weapon.get("mode")) != "melee":
		return Vector3.ZERO
	var vel: Vector3 = target.velocity if "velocity" in target else Vector3.ZERO
	var attack_time := clampf(float(weapon.get("cooldown")) * 0.8, 0.18, 0.7)
	return vel * attack_time * 0.35

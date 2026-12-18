extends RefCounted
## Body collision is NOT the damage hitbox (Micheal).
## Separation keeps rivals/creatures from running through the
## player and is a little bigger than the two damage capsules
## touching (0.35 + 0.35 = 0.70). Damage radii stay at the
## capsule: growing separation must never make ammo that
## visually misses count as a hit.
const BODY_SEPARATION_DISTANCE := 0.95
const DAMAGE_CAPSULE_RADIUS := 0.35
## Vertical pass-through: jumping over a body is allowed,
## no head standing, so separation only applies near level.
const BODY_SEPARATION_MAX_DY := 1.2

## Push to apply to the OTHER body so it ends up outside the
## player's body space. The player is never shoved by a rival
## running into them; the runner gets stopped instead.
static func push_for(player_pos: Vector3, body_pos: Vector3) -> Vector3:
	if absf(player_pos.y - body_pos.y) >= BODY_SEPARATION_MAX_DY:
		return Vector3.ZERO
	var d := body_pos - player_pos
	d.y = 0.0
	if d.length() >= BODY_SEPARATION_DISTANCE:
		return Vector3.ZERO
	if d.length() < 0.001:
		return Vector3(BODY_SEPARATION_DISTANCE, 0.0, 0.0)
	return d.normalized() * (BODY_SEPARATION_DISTANCE - d.length())

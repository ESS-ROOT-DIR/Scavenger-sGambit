extends RefCounted
## Pickable berry bushes (Micheal): pick berries, chance grub,
## regrow over time. Pure logic, farm applies.
## Halved 2026-12-20 07:44: 2 berries -> 1, grub 20% -> 10%.
const REGROW_SECONDS := 4 * 3600
const GRUB_CHANCE := 0.10
const SPOTS := [Vector2(-14,-6),Vector2(12,-14),Vector2(-20,8),Vector2(18,10),
	Vector2(-8,20),Vector2(24,-4),Vector2(-26,-16),Vector2(6,26)]
static func ripe(picked_at: int, now: int) -> bool:
	return picked_at <= 0 or now - picked_at >= REGROW_SECONDS
static func pick_roll(roll: float) -> Dictionary:
	return {"berries": 1, "grub": roll < GRUB_CHANCE}

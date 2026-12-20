extends RefCounted
## Neutral engage (Micheal 2026-12-20 08:44 EST):
## "Neutral Rival, half as likely to engage Player,
## full on defense if player is attacking Neutral."
## Before: neutrals never hunted the player at all.
## Now: an unprovoked neutral engages on a per-act
## roll at half the enemy rate (enemy always), and a
## player attack provokes full defense for a linger
## window regardless of the roll. Pure decision;
## caller owns bodies, rolls, and clocks.

const ENGAGE_CHANCE := 0.5
## Seconds of full defense after the player's last
## hit attempt on the neutral. Shaping.
const DEFENSE_LINGER := 10.0

static func provoked_until(now: float) -> float:
	return now + DEFENSE_LINGER

## roll: the neutral's per-act engage roll in [0,1).
## provoked_until_at: clock time defense ends, -1 if
## never provoked. now: match clock seconds.
static func hunts_player(disposition: String,
		roll: float, provoked_until_at: float,
		now: float) -> bool:
	match disposition:
		"enemy", "nemesis", "aggressive":
			return true
		"neutral":
			if now < provoked_until_at:
				return true
			return roll < ENGAGE_CHANCE
		_:
			return false

extends RefCounted
## Heal rules, single source. Bandage instant 20% max HP.
## Cooked meat 50% max HP over 12 seconds (HoT).

const BANDAGE_PCT := 0.20
const MEAT_PCT := 0.50
const MEAT_SECONDS := 12.0
const GCD_SECONDS := 1.0

static func bandage_heal(max_health: float,
		heal_mult: float = 1.0) -> float:
	return max_health * BANDAGE_PCT * heal_mult

static func meat_total(max_health: float,
		heal_mult: float = 1.0) -> float:
	return max_health * MEAT_PCT * heal_mult

static func meat_tick(max_health: float, delta: float,
		heal_mult: float = 1.0) -> float:
	return meat_total(max_health, heal_mult) / MEAT_SECONDS * delta

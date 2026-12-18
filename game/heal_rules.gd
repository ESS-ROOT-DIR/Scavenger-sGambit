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

## Auto-healing (Micheal): sensible priority, no waste.
## Nothing above 85% HP. Cooked meat (big HoT) for deep
## hurt, bandage (instant) for moderate hurt. A lone big
## item waits rather than overhealing a scratch. While a
## meat HoT ticks, only an emergency bandage at <=35%.
static func auto_heal_choice(frac: float, bandages: int,
		meats: int, hot_active: bool,
		bandage_pct: float = BANDAGE_PCT,
		meat_pct: float = MEAT_PCT) -> String:
	if frac > 0.85 or frac <= 0.0:
		return ""
	if hot_active:
		return "bandage" if frac <= 0.35 and bandages > 0 else ""
	var missing := 1.0 - frac
	if meats > 0 and frac <= 0.65 and missing >= meat_pct * 0.7:
		return "cooked_meat"
	if bandages > 0 and missing >= bandage_pct * 0.6:
		return "bandage"
	if frac <= 0.5 and meats > 0:
		return "cooked_meat"
	if frac <= 0.5 and bandages > 0:
		return "bandage"
	return ""

## Hurt with nothing usable: craft the cheap instant first
## (bandage, 3 grasses), else cook meat. Only at <=65%
## so survival crafting never eats armor/weapon materials
## for a scratch; normal auto-craft stocks above that.
static func auto_heal_craft(frac: float, bandages: int,
		meats: int, herbs: int, raw_meat: int, wood: int,
		hot_active: bool) -> String:
	if frac > 0.65 or frac <= 0.0:
		return ""
	if hot_active and frac > 0.35:
		return ""
	if bandages <= 0 and herbs >= 3:
		return "bandage"
	if meats <= 0 and raw_meat >= 1 and wood >= 1:
		return "cooked_meat"
	return ""

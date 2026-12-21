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

## Auto-healing order law (Micheal, 2026-12-18): bandages
## ALWAYS checked first, cooked meat ALWAYS checked second.
## The old deep-hurt-meat-first order caused the not-healing
## loop: meat HoT started, then bandages were blocked above
## 35% while the HoT could not keep up, so the player sat
## hurt with a pocket full of bandages. Bandage instant
## first kills the loop; meat is the second check, used
## when no bandage can answer. A ticking HoT blocks only
## re-eating meat, never the bandage check. Nothing above
## 85% HP; a lone meat still waits rather than overhealing
## a scratch.
const AUTO_HEAL_ORDER := ["bandage", "cooked_meat"]
static func auto_heal_choice(frac: float, bandages: int,
		meats: int, hot_active: bool,
		bandage_pct: float = BANDAGE_PCT,
		meat_pct: float = MEAT_PCT) -> String:
	if frac > 0.85 or frac <= 0.0:
		return ""
	var missing := 1.0 - frac
	# First check, always: bandage.
	if bandages > 0 and missing >= bandage_pct * 0.6:
		return "bandage"
	if frac <= 0.5 and bandages > 0:
		return "bandage"
	# Second check, always: cooked meat. A ticking HoT
	# blocks re-eating at moderate hurt, never deep
	# hurt with no bandage to answer (Micheal
	# 2026-12-21 09:17: cooked meat should be eaten
	# if no bandages and under 50% HP; the HoT block
	# was the sometimes-it-doesn't).
	if hot_active and not (frac < 0.5 and bandages <= 0):
		return ""
	if meats > 0 and frac <= 0.65 and missing >= meat_pct * 0.7:
		return "cooked_meat"
	if frac <= 0.5 and meats > 0:
		return "cooked_meat"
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

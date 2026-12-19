extends RefCounted
## Auto-level: 9 boosts levels2-10, level5 proper skill, level10 best.
## P0 fix (2026-12-18): these were display strings nothing applied.
## EFFECTS is the applied twin of TABLE, same order (level-2 index):
## every string has a real effect dict, totals() sums levels 2..level,
## and main folds totals into _effect() so every existing consumer
## (damage, max HP, speed, crit, shield, heal, armor) plus the named
## ability sites read one modular source. Named L5/L10 skills ride
## existing systems where one exists (Arcane Nova = auto_nova proc,
## Starfall barrage = auto_volley, Eclipse = auto_bigshot, Fan of
## Knives = the climber fan tick); the rest are named effect keys
## consumed at their ability site in main.gd. No hollow lines: the
## pin asserts every TABLE entry has a non-empty EFFECTS entry.
const TABLE := {
	"shield": ["+25% damage", "+40 HP", "+5% speed", "Slam stun +1s", "+25% damage", "+60 HP", "Armor +2", "+5% speed", "Bulwark 50HP bubble"],
	"archer": ["+25% damage", "+15% crit", "+4% speed", "Scatter volley", "+25% damage", "+20% crit", "+4% speed", "Trap cooldown -30%", "Deadeye: back shots x4"],
	"climber": ["+25% damage", "+4% speed", "+30 HP", "Grapple slam", "+25% damage, Elusive +10% dodge", "Skyhook grapple +4% speed", "Landing slam x3", "Elusive +10% dodge (45% cap)", "Fan of Knives"],
	"bomber": ["+25% damage", "+40 HP", "+4% speed", "Big bomb +50% radius", "+25% damage", "Fire trail +50%", "+40 HP", "Rocket cooldown -25%", "Death boom x2"],
	"mage": ["+25% damage", "Bubble +20HP", "+4% speed", "Frost Nova freeze +1s", "+25% damage", "+15% crit", "Blink phase +0.5s", "+30 HP", "Arcane Nova"],
	"healer": ["+25% damage", "+40 HP", "Heal +50%", "Sanctuary Grace", "+25% damage", "+4% speed", "Bandage +50%", "+40 HP", "Revive Grace"],
	"phantom": ["+25% damage", "Lifesteal +5%", "+4% speed", "Veil strike x2", "+25% damage, Elusive +10% dodge", "Lifesteal +5%", "+30 HP", "Elusive +10% dodge (45% cap)", "Nightmare veil"],
	"monk": ["+25% damage", "+4% speed", "+40 HP", "Roundhouse", "+25% damage", "+15% crit", "+4% speed", "Stomp shockwave", "Fists of Fury x2"],
	"starfall": ["+25% damage", "+4% speed", "+15% crit", "Starfall barrage", "+25% damage", "+30 HP", "Blink +50% distance", "+15% crit", "Eclipse artillery"],
}
## Bulwark note: Micheal's ruling is L10 Bulwark is Atlas's
## OWN 50 HP bubble passive, refills after 10s clean (the
## shield refill delay in main). Heroic Leap gives the ally
## the 20 bubble, not himself. The earlier friend-only
## reading left L10 Atlas with no bubble at all (his
## 2026-12-19 level-ten report); shield effect is the fix.
const EFFECTS := {
	"shield": [{"damage": 0.25}, {"max_health": 40.0},
		{"move_speed": 0.05}, {"slam_stun": 1.0}, {"damage": 0.25},
		{"max_health": 60.0}, {"armor": 2.0}, {"move_speed": 0.05},
		{"shield": 50.0}],
	"archer": [{"damage": 0.25}, {"crit_chance": 0.15},
		{"move_speed": 0.04}, {"scatter_volley": 1.0},
		{"damage": 0.25}, {"crit_chance": 0.20},
		{"move_speed": 0.04}, {"trap_cooldown": -0.30},
		{"deadeye_back": 2.0}],
	"climber": [{"damage": 0.25}, {"move_speed": 0.04},
		{"max_health": 30.0}, {"grapple_slam": 1.0},
		{"damage": 0.25, "elusive_bonus": 0.10},
		{"move_speed": 0.04, "skyhook": 1.0},
		{"landing_slam_bonus": 2.0}, {"elusive_bonus": 0.10},
		{"fan_of_knives": 1.0}],
	"bomber": [{"damage": 0.25}, {"max_health": 40.0},
		{"move_speed": 0.04}, {"big_bomb_radius": 0.50},
		{"damage": 0.25}, {"fire_trail": 0.50},
		{"max_health": 40.0}, {"dash_cooldown": -0.25},
		{"death_boom": 1.0}],
	"mage": [{"damage": 0.25}, {"shield": 20.0},
		{"move_speed": 0.04}, {"frost_freeze": 1.0},
		{"damage": 0.25}, {"crit_chance": 0.15},
		{"blink_phase": 0.5}, {"max_health": 30.0},
		{"auto_nova": 1.0}],
	"healer": [{"damage": 0.25}, {"max_health": 40.0},
		{"heal_mult": 0.50}, {"sanctuary_grace": 1.0},
		{"damage": 0.25}, {"move_speed": 0.04},
		{"bandage_mult": 0.50}, {"max_health": 40.0},
		{"revive_grace": 1.0}],
	"phantom": [{"damage": 0.25}, {"lifesteal_bonus": 0.05},
		{"move_speed": 0.04}, {"veil_strike": 1.0},
		{"damage": 0.25, "elusive_bonus": 0.10},
		{"lifesteal_bonus": 0.05},
		{"max_health": 30.0}, {"elusive_bonus": 0.10},
		{"nightmare_veil": 1.0}],
	"monk": [{"damage": 0.25}, {"move_speed": 0.04},
		{"max_health": 40.0}, {"roundhouse": 1.0},
		{"damage": 0.25}, {"crit_chance": 0.15},
		{"move_speed": 0.04}, {"stomp_shockwave": 1.0},
		{"fists_of_fury": 1.0}],
	"starfall": [{"damage": 0.25}, {"move_speed": 0.04},
		{"crit_chance": 0.15}, {"auto_volley": 1.0},
		{"damage": 0.25}, {"max_health": 30.0},
		{"blink_distance": 0.50}, {"crit_chance": 0.15},
		{"auto_bigshot": 1.0}],
}
const CLASSES := ["shield", "archer", "climber", "bomber", "mage",
	"healer", "phantom", "monk", "starfall"]

static func boost(class_id: String, level: int) -> String:
	if level < 2 or level > 10: return ""
	var row: Array = TABLE.get(class_id, [])
	return str(row[level - 2]) if level - 2 < row.size() else ""

## Applied effects of one level's boost ({} outside 2-10).
static func effects_at(class_id: String, level: int) -> Dictionary:
	if level < 2 or level > 10: return {}
	var row: Array = EFFECTS.get(class_id, [])
	return row[level - 2] if level - 2 < row.size() else {}

## Summed applied effects for every boost earned up to level.
## Level 1 (and unknown classes) total empty: no free power.
static func totals(class_id: String, level: int) -> Dictionary:
	var out := {}
	for lv in range(2, clampi(level, 1, 10) + 1):
		for key in effects_at(class_id, lv):
			out[key] = float(out.get(key, 0.0)) \
				+ float(effects_at(class_id, lv)[key])
	return out

static func effect(class_id: String, level: int, name: String) -> float:
	return float(totals(class_id, level).get(name, 0.0))

## Inherent self bubble from level 1. Merlin only: his
## bubble is identity. Atlas gets NO early self bubble
## (Micheal 2026-12-19, Iris/Atlas bubble report): his
## own bubble is Bulwark at L10 through the shield
## effect above, never before.
## Artemis and everyone else: zero. Relic/affix shield
## effects still apply on top through _effect.
static func base_bubble(class_id: String) -> float:
	return 20.0 if class_id == "mage" else 0.0

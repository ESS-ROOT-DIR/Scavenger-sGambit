extends RefCounted
## Hero level 1-20 skill gates (Micheal, 2026-12-15): every
## ability gated, Bulwark not early. Pure data + reads; prereq
## chains stay in data/skills/*.tres and the skill tree, this
## module owns only the level axis.
##
## Audit vs shipped: main.gd SKILL_LEVEL_GATES covers 9 of 19
## skills (unlisted open at 1), Bulwark at 4 — early. XP curve
## 20 x level per level-up, cap none stated. This table gates
## all 20 across 1-20, Bulwark at 10, capstone Fan of Knives 20.
## Wiring replaces SKILL_LEVEL_GATES reads with gate_for().

const MAX_LEVEL := 20
const XP_PER_LEVEL := 20 ## xp to next = XP_PER_LEVEL x level

const GATES := {
	"vitality": 1, "sharpness": 1, "swift": 1, "roundhouse": 1,
	"vitality2": 3, "sharpness2": 3, "swift2": 3,
	"deadly_eye": 5, "killer_blow": 5, "nimble": 5,
	"offhand": 7, "second_wind": 7,
	"deadly_eye2": 9,
	"bulwark": 10,
	"crossbow": 12, "track_ambush": 12,
	"second_wind2": 14, "thorns_poise": 14,
	"ballistics": 17,
	"fan_of_knives": 20,
}

static func gate_for(skill_id: String) -> int:
	## Unknown skills gate at MAX: new ability without a gate
	## entry fails closed, never opens early by accident.
	return int(GATES.get(skill_id, MAX_LEVEL))

static func level_ok(level: int, skill_id: String) -> bool:
	return clampi(level, 1, MAX_LEVEL) >= gate_for(skill_id)

static func xp_to_next(level: int) -> int:
	if level >= MAX_LEVEL:
		return 0
	return XP_PER_LEVEL * clampi(level, 1, MAX_LEVEL)

## Total XP to reach a level from 1, on the shipped curve.
static func total_xp_for_level(level: int) -> int:
	var total := 0
	for l in range(1, clampi(level, 1, MAX_LEVEL)):
		total += XP_PER_LEVEL * l
	return total

static func level_for_total_xp(total_xp: int) -> int:
	var level := 1
	var left := maxi(0, total_xp)
	while level < MAX_LEVEL and left >= XP_PER_LEVEL * level:
		left -= XP_PER_LEVEL * level
		level += 1
	return level

## Skill ids whose gate opens at or below level, sorted by gate.
static func open_at(level: int) -> Array:
	var out: Array = []
	for gate in range(1, MAX_LEVEL + 1):
		var bucket: Array = []
		for id in GATES:
			if int(GATES[id]) == gate \
					and gate <= clampi(level, 1, MAX_LEVEL):
				bucket.append(id)
		bucket.sort()
		out.append_array(bucket)
	return out

## Next gate above level: {level, skills[]} or {} at cap.
static func next_gate(level: int) -> Dictionary:
	var best := MAX_LEVEL + 1
	for id in GATES:
		if int(GATES[id]) > level and int(GATES[id]) < best:
			best = int(GATES[id])
	if best > MAX_LEVEL:
		return {}
	var skills: Array = []
	for id in GATES:
		if int(GATES[id]) == best:
			skills.append(id)
	skills.sort()
	return {"level": best, "skills": skills}

## Rows for skill panel: every skill, gate, locked reason.
static func rows(level: int) -> Array:
	var out: Array = []
	for id in open_at(MAX_LEVEL):
		var gate := gate_for(id)
		out.append({"id": id, "gate": gate,
			"locked": level < gate,
			"reason": "" if level >= gate else
				"Unlocks at level %d." % gate})
	return out

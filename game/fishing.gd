extends RefCounted
## Fishing rules as pure functions: the pond table, bite windows,
## cast quality, the catch roll, and the hook window. No nodes, no
## clock, no match state. Callers pass the farm phase and an RNG, so a
## save plus its inputs always reproduce the same catch.

## Fixed order. Iteration order is part of determinism: never sort it.
const ORDER := ["minnow", "perch", "carp", "eel", "catfish", "ember_koi"]

## bite: any | day | dusk | night. The farm has no dawn phase, so
## the Catfish window is dusk only.
const FISH := {
	"minnow": {"title": "Minnow", "rarity": 0, "bite": "any", "pond_weight": 40.0, "hook_ms": 500},
	"perch": {"title": "Perch", "rarity": 0, "bite": "any", "pond_weight": 30.0, "hook_ms": 450},
	"carp": {"title": "Carp", "rarity": 1, "bite": "day", "pond_weight": 15.0, "hook_ms": 350},
	"eel": {"title": "Eel", "rarity": 1, "bite": "night", "pond_weight": 10.0, "hook_ms": 300},
	"catfish": {"title": "Catfish", "rarity": 2, "bite": "dusk", "pond_weight": 4.0, "hook_ms": 250},
	"ember_koi": {"title": "Ember Koi", "rarity": 2, "bite": "any", "pond_weight": 1.0, "hook_ms": 250},
}

## Cast timing error, in milliseconds off the centre of the bar.
const PERFECT_MS := 50.0
const GOOD_MS := 150.0

## Farm clock: real time of day. Match phases never feed the pond.
static func farm_phase(hour: int) -> String:
	if hour >= 6 and hour < 17:
		return "day"
	if hour >= 17 and hour < 19:
		return "dusk"
	return "night"

static func bite_ok(fish_id: String, phase: String) -> bool:
	if not FISH.has(fish_id):
		return false
	match str(FISH[fish_id]["bite"]):
		"any":
			return true
		"day":
			return phase == "day"
		"dusk":
			return phase == "dusk"
		"night":
			return phase == "night"
	return false

static func quality_from_error(error_ms: float) -> String:
	var off := absf(error_ms)
	if off <= PERFECT_MS:
		return "perfect"
	if off <= GOOD_MS:
		return "good"
	return "miss"

## A miss still lands a fish, but only common ones. A perfect cast
## scales rarer fish up: x1.5 for rarity 1, x2 for rarity 2.
static func pick_fish(rng: RandomNumberGenerator, phase: String, quality: String) -> String:
	var ids: Array = []
	var weights: Array = []
	var total := 0.0
	for id in ORDER:
		var rarity := int(FISH[id]["rarity"])
		if not bite_ok(id, phase):
			continue
		if quality == "miss" and rarity > 0:
			continue
		var w := float(FISH[id]["pond_weight"])
		if quality == "perfect":
			w *= 1.0 + 0.5 * rarity
		ids.append(id)
		weights.append(w)
		total += w
	if ids.is_empty():
		return ""
	var roll := rng.randf() * total
	for i in ids.size():
		roll -= float(weights[i])
		if roll < 0.0:
			return str(ids[i])
	return str(ids[ids.size() - 1])

static func hook_ok(fish_id: String, reaction_ms: float) -> bool:
	if not FISH.has(fish_id):
		return false
	return reaction_ms >= 0.0 and reaction_ms <= float(FISH[fish_id]["hook_ms"])

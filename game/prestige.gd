extends RefCounted
## Prestige tiers. Pure functions over a record Dictionary:
## {"victories": int, "victories_by_difficulty": [n,n,n,n],
##  "classes_won": [ids], "hell_victories": int}
## victories_by_difficulty is Diablo order [Normal, Hard, Hell,
## Nightmare], the same order meta.gd records wins in.
## First gate (Micheal, 2026-12-21 13:30 EST): beat the
## Nightmare Nemesis. Beating Act Four unlocks the next
## difficulty and the nemesis is free loot if you win; the
## only divergence is prestige needs the Nightmare nemesis
## kill itself. No prestige before that, however many wins
## are farmed. Higher tiers stack difficulty wins and class breadth
## on top of the Nightmare win, monotonic, so one farmed build
## cannot climb alone. Prestige is mastery made visible, not
## power bought: perks are small, capped, mostly convenience.
## The reset plan is data the caller applies; this module never
## touches a save.

const DIFFICULTY_NAMES := ["Normal", "Hard", "Hell", "Nightmare"]
const NIGHTMARE := 3

const TIERS := [
	{"tier": 1, "title": "Scavenger", "victories": 1,
		"min_difficulty_wins": [0, 0, 0, 1], "classes": 1},
	{"tier": 2, "title": "Raider", "victories": 4,
		"min_difficulty_wins": [1, 1, 1, 1], "classes": 2},
	{"tier": 3, "title": "Apex-Touched", "victories": 6,
		"min_difficulty_wins": [1, 1, 1, 2], "classes": 3},
	{"tier": 4, "title": "Eclipse Walker", "victories": 10,
		"min_difficulty_wins": [1, 1, 2, 2], "classes": 4},
	{"tier": 5, "title": "Starfall Legend", "victories": 15,
		"min_difficulty_wins": [1, 1, 2, 3], "classes": 6},
]

## The first prestige gate, plain: the Nightmare Nemesis
## kill in the record. A Nightmare Act Four victory alone
## (extract, arena death, timeout) never opens it.
static func first_gate_met(record: Dictionary) -> bool:
	return int(record.get("nightmare_nemesis_wins", 0)) >= 1

static func first_gate_text(record: Dictionary) -> String:
	if first_gate_met(record):
		return "Prestige gate open: Nightmare Nemesis beaten."
	return "Prestige unlocks: beat the Nightmare Nemesis."

## Per-tier perks, cumulative. Shard bonus is deliberately tiny:
## prestige widens the start, it does not buy the run.
const PERKS := {
	1: {"starting_bait": 2, "shard_bonus_pct": 0.02},
	2: {"starting_embers": 10, "shard_bonus_pct": 0.02},
	3: {"starting_bait": 2, "mailbox_gift_chance": 0.10},
	4: {"starting_embers": 20, "shard_bonus_pct": 0.02},
	5: {"starting_bait": 4, "shard_bonus_pct": 0.02,
		"title_glow": true},
}

static func _wins_at(record: Dictionary, difficulty: int) -> int:
	var by_diff: Array = record.get("victories_by_difficulty", [])
	if difficulty < by_diff.size():
		return int(by_diff[difficulty])
	return 0

static func tier_met(record: Dictionary, tier_def: Dictionary) -> bool:
	if not first_gate_met(record):
		return false
	if int(record.get("victories", 0)) < int(tier_def["victories"]):
		return false
	var classes: Array = record.get("classes_won", [])
	if classes.size() < int(tier_def["classes"]):
		return false
	for d in 4:
		if _wins_at(record, d) < int(tier_def["min_difficulty_wins"][d]):
			return false
	return true

## Highest tier the record qualifies for, 0 = none yet.
static func tier_of(record: Dictionary) -> int:
	var tier := 0
	for tier_def in TIERS:
		if tier_met(record, tier_def):
			tier = int(tier_def["tier"])
	return tier

static func title_of(tier: int) -> String:
	for tier_def in TIERS:
		if int(tier_def["tier"]) == tier:
			return str(tier_def["title"])
	return "Unranked"

## What the next tier still needs, as display-ready strings.
## Empty when maxed.
static func next_tier_needs(record: Dictionary) -> Array:
	var tier := tier_of(record)
	if tier >= TIERS.size():
		return []
	var def: Dictionary = TIERS[tier]
	var needs: Array = []
	var wins_needed := int(def["victories"]) \
		- int(record.get("victories", 0))
	if wins_needed > 0:
		needs.append("%d more victories" % wins_needed)
	var class_needed := int(def["classes"]) \
		- (record.get("classes_won", []) as Array).size()
	if class_needed > 0:
		needs.append("win with %d more classes" % class_needed)
	for d in 4:
		var short := int(def["min_difficulty_wins"][d]) - _wins_at(record, d)
		if short > 0:
			if d == NIGHTMARE and tier == 0:
				needs.append("beat Act Four on Nightmare")
			else:
				needs.append("%d more %s victories" % [short,
					DIFFICULTY_NAMES[d]])
	if tier == 0 and not first_gate_met(record):
		needs.append("beat the Nightmare Nemesis")
	return needs

## Cumulative perks at a tier.
static func perks_of(tier: int) -> Dictionary:
	var out := {"starting_bait": 0, "starting_embers": 0,
		"shard_bonus_pct": 0.0, "mailbox_gift_chance": 0.0,
		"title_glow": false}
	for t in range(1, tier + 1):
		for key in PERKS.get(t, {}):
			if out[key] is bool:
				out[key] = bool(PERKS[t][key])
			else:
				out[key] = out[key] + PERKS[t][key]
	return out

## Prestige reset plan: what a prestige cycle keeps and resets.
## The farm, rivals, heirlooms, and class mastery are the player's
## history and stay. Shards, store unlocks, and difficulty ceiling
## reset so the climb is real. Caller applies; nothing here mutates.
static func reset_plan() -> Dictionary:
	return {
		"keep": ["rival_state", "farm_plots", "farm_storage",
			"heirlooms", "fish_stock", "embers", "mail",
			"mage_victory", "world_seed"],
		"reset": ["shards", "unlocks", "difficulty",
			"difficulty_unlocked_max", "best_act"],
		"note": "Prestige keeps history, resets power.",
	}

static func dispositions(rivals: Array, friend: String, rng: RandomNumberGenerator) -> Dictionary:
	var out := {}
	var pool := rivals.duplicate()
	pool.erase(friend)
	pool.shuffle()
	out[friend] = "friendly"
	for i in range(mini(2, pool.size())):
		out[pool[i]] = "neutral"
	for rival in pool:
		if not out.has(rival):
			out[rival] = "enemy"
	return out

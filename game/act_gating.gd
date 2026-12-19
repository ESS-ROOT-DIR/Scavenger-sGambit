extends RefCounted
## Act gating (Micheal 2026-12-19): the gambit opens up
## act by act. Act 1 is the shallow end: no beasts, no
## iron, no ironwood, no gold, no chests. Act 3 is where
## deer, boar, rats and poison arrive. Wolves travel in
## packs and only in nemesis stages; bats belong to the
## nemesis too (roost/swarm bats from kills are the
## vengeful-bat law, separate from wild bat spawns).
##
## Act index is 0-based here (act 0 = Act 1), matching
## main.gd. Act 4 (index 4) is the nemesis arena.
## Pure tables: main/seasonal/match_loops consult these,
## never the other way round.

const NEMESIS_ACT := 4

## Wild creature kinds allowed per act. Rabbits graze from
## Act 1 (Artemis bond). Beasts start Act 2. Deer (stag/
## fawn), boar and rats start Act 3. Wolves and wild bats
## are nemesis-stage only, in packs.
const CREATURES_BY_ACT := {
	0: ["rabbit"],
	1: ["rabbit", "beast"],
	2: ["rabbit", "beast", "stag", "fawn", "boar", "rat"],
	3: ["rabbit", "beast", "stag", "fawn", "boar", "rat"],
	4: ["rabbit", "beast", "stag", "fawn", "boar", "rat",
		"wolf", "bat"],
}
## Resource node kinds allowed per act. Iron and gold are
## Act 2+; tree tiers (ironwood/heartwood) gate below.
const NODES_BY_ACT := {
	0: ["tree", "rock", "herb"],
	1: ["tree", "rock", "herb", "iron", "gold"],
	2: ["tree", "rock", "herb", "iron", "gold"],
	3: ["tree", "rock", "herb", "iron", "gold"],
	4: ["tree", "rock", "herb", "iron", "gold"],
}
## Highest resource tier per act: Act 1 plain wood/stone/
## herb only (no ironwood), tier 2 from Act 2, tier 3
## from Act 2 small (existing ladder above the gate).
const MAX_TIER_BY_ACT := [1, 3, 3, 3, 3]
## Loot chests: none in Act 1, hidden rooms/tops after.
const CHEST_FIRST_ACT := 1
## Poison arrives Act 3: rat bites poison from Act 3 on,
## never before, however the rat got there.
const POISON_FIRST_ACT := 2
## Wolves in packs (shaping: 3-5), nemesis stages only.
const WOLF_PACK_MIN := 3
const WOLF_PACK_MAX := 5

static func creature_allowed(kind: String, act: int) -> bool:
	var row: Array = CREATURES_BY_ACT.get(
		clampi(act, 0, NEMESIS_ACT), [])
	return kind in row

static func node_allowed(kind: String, act: int) -> bool:
	var row: Array = NODES_BY_ACT.get(
		clampi(act, 0, NEMESIS_ACT), [])
	return kind in row

static func max_tier(act: int) -> int:
	return int(MAX_TIER_BY_ACT[clampi(act, 0, NEMESIS_ACT)])

static func chests_allowed(act: int) -> bool:
	return act >= CHEST_FIRST_ACT and act < NEMESIS_ACT

static func poison_allowed(act: int) -> bool:
	return act >= POISON_FIRST_ACT

static func is_nemesis_stage(act: int) -> bool:
	return act >= NEMESIS_ACT

## Filter a spawn plan through the gate. Wolves collapse
## to one pack roll in nemesis stages and vanish elsewhere;
## wild bats vanish outside nemesis stages.
static func gate_spawn_plan(plan: Dictionary, act: int,
		rng: RandomNumberGenerator = null) -> Dictionary:
	var out := {}
	for kind in plan:
		if not creature_allowed(str(kind), act):
			continue
		out[kind] = int(plan[kind])
	if act >= 2 and act < NEMESIS_ACT:
		# Act 3: deer present and exactly four boar
		# (high-tier food), whatever the season said.
		out["boar"] = 4
		if int(out.get("stag", 0)) + int(out.get("fawn", 0)) <= 0:
			out["stag"] = 2
		if int(out.get("rat", 0)) <= 0:
			out["rat"] = 6
	if is_nemesis_stage(act):
		var pack := WOLF_PACK_MIN
		if rng != null:
			pack = rng.randi_range(WOLF_PACK_MIN, WOLF_PACK_MAX)
		out["wolf"] = pack
		if int(out.get("bat", 0)) <= 0:
			out["bat"] = 5
	return out

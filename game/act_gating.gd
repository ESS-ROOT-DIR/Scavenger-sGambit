extends RefCounted
## Act gating (Micheal 2026-12-19): the gambit opens up
## act by act. Act 1 is the shallow end: no beasts, no
## iron, no ironwood, no gold, no chests. Act 3 is where
## deer, rats and poison arrive. Boar not until Act 4
## (Micheal 2026-12-20 correction). Wolves travel in
## packs and only in nemesis stages. Wild bats roost in
## every act, floor five, plus five extra in the nemesis
## stage (Micheal 2026-12-19 endgame fix: the endgame
## swarm needs wild bats present to swarm; roost/swarm
## bats from kills are the vengeful-bat law, separate).
##
## Act index is 0-based here (act 0 = Act 1), matching
## main.gd. Act 4 (index 4) is the nemesis arena.
## Pure tables: main/seasonal/match_loops consult these,
## never the other way round.

const NEMESIS_ACT := 4

## Wild creature kinds allowed per act. Rabbits graze from
## Act 1 (Artemis bond). Beasts start Act 2. Deer (stag/
## fawn) and rats start Act 3, boar Act 4. Wild bats roost in
## every act. Wolves are nemesis-stage only, in packs.
const CREATURES_BY_ACT := {
	0: ["rabbit", "bat"],
	1: ["rabbit", "beast", "bat"],
	2: ["rabbit", "beast", "stag", "fawn", "rat", "bat"],
	3: ["rabbit", "beast", "stag", "fawn", "boar", "rat", "bat"],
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
## Highest resource tier per act (Micheal 2026-12-20):
## Act 1 plain wood/stone/herb only, tier 2 (iron,
## ironwood) from Act 2, tier 3 (mithril, Heartwood)
## from Act 3. Nemesis arena keeps tier 3.
const MAX_TIER_BY_ACT := [1, 2, 3, 3, 3]
## Loot chests: none in Act 1, hidden rooms/tops after.
const CHEST_FIRST_ACT := 1
## Poison arrives Act 3: rat bites poison from Act 3 on,
## never before, however the rat got there.
const POISON_FIRST_ACT := 2
## Wolves in packs (Micheal 2026-12-21 more
## wolves, 2026-12-22 "like two spawn if I'm
## lucky": shaping 9-12, was 6-9), nemesis only.
const WOLF_PACK_MIN := 9
const WOLF_PACK_MAX := 12
## Wild bats: floor five every act, five extra nemesis.
const BAT_FLOOR := 5
const BAT_NEMESIS_EXTRA := 5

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
## to one pack roll in nemesis stages and vanish elsewhere.
## Wild bats floor at five in every act whatever the
## season said (winter crash included), plus five extra
## in the nemesis stage.
static func gate_spawn_plan(plan: Dictionary, act: int,
		rng: RandomNumberGenerator = null) -> Dictionary:
	var out := {}
	for kind in plan:
		if not creature_allowed(str(kind), act):
			continue
		out[kind] = int(plan[kind])
	if act >= 2 and act < NEMESIS_ACT:
		# Act 3: deer and rats present whatever the
		# season said. Boar not until Act 4, exactly
		# four there (high-tier food).
		if act == 3:
			out["boar"] = 4
		# At least two deer: winter stag rounds to
		# one, which slipped the old zero-only floor.
		if int(out.get("stag", 0)) + int(out.get("fawn", 0)) < 2:
			out["stag"] = 2 - int(out.get("fawn", 0))
		if int(out.get("rat", 0)) <= 0:
			out["rat"] = 6
	if is_nemesis_stage(act):
		# Nemesis stage (Micheal 2026-12-20): only
		# wolves and one nemesis. No stag, boar, bats,
		# or other wildlife in the arena.
		var pack := WOLF_PACK_MIN
		if rng != null:
			pack = rng.randi_range(WOLF_PACK_MIN, WOLF_PACK_MAX)
		return {"wolf": pack}
	out["bat"] = maxi(int(out.get("bat", 0)), BAT_FLOOR)
	return out

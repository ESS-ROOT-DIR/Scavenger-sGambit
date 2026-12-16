extends RefCounted
## The Gambit: unbanked run shards. Pure state machine over a plain
## Dictionary, so main.gd, tests, and a future save migration all
## drive the same rules. Shards earned in a run sit unbanked.
## At the portal the player chooses: Extract (bank everything, run
## ends safe) or Push (carry unbanked into the next act at +25%
## interest, still at risk). Death loses half the unbanked pile.
## Victory banks everything. That choice is the game in the name.
##
## Faucet caps keep farming from outpaying fighting: node shards
## cap 40/act, craft shards 15/act, rival repeat kills in one act
## pay 5/2/1/0 because rivals respawn. Difficulty multiplies
## rewards with a carried fraction, never per-event rounding.

const PUSH_INTEREST := 0.25
const DEATH_LOSS := 0.0  # shards keep all death/disconnect, season only wipe
const SOURCE_CAPS := {"node": 40, "craft": 15}
const RIVAL_KILL_PAY := [5, 2, 1, 0]

static func reward_mult(difficulty: int) -> float:
	return 1.0 + clampi(difficulty, 0, 3) * 0.75

static func new_state() -> Dictionary:
	return {"unbanked": 0, "banked": 0, "remainder": 0.0,
		"act": 0, "source_this_act": {}, "rival_kills_this_act": {},
		"by_source": {}, "pushes": 0, "extracted": false}

## Earn base shards from a source. Returns shards actually added
## to the unbanked pile after caps and difficulty. Caps count
## base shards, so difficulty never lets farming around them.
static func earn(state: Dictionary, base: int, source: String,
		difficulty: int = 0) -> int:
	if base <= 0 or bool(state.get("extracted", false)):
		return 0
	var allowed := base
	if SOURCE_CAPS.has(source):
		var used := int(state["source_this_act"].get(source, 0))
		allowed = mini(base, maxi(0, int(SOURCE_CAPS[source]) - used))
		if allowed <= 0:
			return 0
		state["source_this_act"][source] = used + allowed
	var exact := allowed * reward_mult(difficulty) \
		+ float(state.get("remainder", 0.0))
	var paid := int(floor(exact))
	state["remainder"] = exact - paid
	state["unbanked"] = int(state["unbanked"]) + paid
	state["by_source"][source] = int(
		state["by_source"].get(source, 0)) + paid
	return paid

## Rival kill pay decays per rival per act: 5/2/1/0 base.
static func earn_rival_kill(state: Dictionary, rival_id: String,
		difficulty: int = 0) -> int:
	var kills := int(state["rival_kills_this_act"].get(rival_id, 0))
	state["rival_kills_this_act"][rival_id] = kills + 1
	var base: int = RIVAL_KILL_PAY[mini(kills, RIVAL_KILL_PAY.size() - 1)]
	return earn(state, base, "rival", difficulty)

## Portal choice projections, for the UI to show honest numbers.
static func extract_value(state: Dictionary) -> int:
	return int(state["unbanked"])

static func push_value(state: Dictionary) -> int:
	return int(floor(int(state["unbanked"]) * (1.0 + PUSH_INTEREST)))

## Extract: bank the pile, run ends. Returns banked amount.
static func extract(state: Dictionary) -> int:
	var amount := int(state["unbanked"])
	state["banked"] = int(state["banked"]) + amount
	state["unbanked"] = 0
	state["extracted"] = true
	return amount

## Push: interest on the pile, carry it into the next act at risk.
## Per-act caps and rival-kill decay reset. Returns new pile.
static func push(state: Dictionary) -> int:
	state["unbanked"] = push_value(state)
	state["act"] = int(state["act"]) + 1
	state["pushes"] = int(state["pushes"]) + 1
	state["source_this_act"] = {}
	state["rival_kills_this_act"] = {}
	return int(state["unbanked"])

## Death: whole unbanked pile banks, nothing lost.
## Returns {"lost": n, "banked": n}.
static func death(state: Dictionary) -> Dictionary:
	var pile := int(state["unbanked"])
	var lost := int(floor(pile * DEATH_LOSS))
	var kept := pile - lost
	state["banked"] = int(state["banked"]) + kept
	state["unbanked"] = 0
	return {"lost": lost, "banked": kept}

## Victory banks everything, no loss, no interest needed.
static func victory(state: Dictionary) -> int:
	return extract(state)

## Expected value of pushing versus extracting, given the player's
## honest chance of surviving the next act. Push wins when
## survival > 1 / (1 + interest) = 0.8 before new earnings; the
## UI can show the break-even instead of vibes.
static func push_breakeven_survival() -> float:
	return 1.0 / (1.0 + PUSH_INTEREST)
